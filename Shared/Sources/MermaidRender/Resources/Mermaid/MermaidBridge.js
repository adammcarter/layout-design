// The page's side of MermaidRender: draws one Mermaid text into #host and says how big it is.
// Runs in its own script world, so nothing in the page can reach it.
(() => {
  'use strict';

  const themes = { light: 'default', dark: 'dark' };
  const fontFamily = '-apple-system, system-ui, "Helvetica Neue", sans-serif';
  // Mermaid scopes this under the drawing's id, so it reaches every element in it.
  const noShadows = '* { filter: none !important; }';

  let drawings = 0;

  const settings = (appearance, textLimit) => ({
    startOnLoad: false,
    securityLevel: 'strict',
    suppressErrorRendering: true,
    deterministicIds: true,
    maxTextSize: textLimit,
    theme: themes[appearance] || themes.light,
    fontFamily,
    altFontFamily: fontFamily,
    themeCSS: noShadows,
  });

  // A message can quote the text it refuses, so it is cut short; the app cuts it again.
  const messageLimit = 500;

  const messageOf = (error) => {
    const text = String((error && error.message) || error || '').trim();
    return (text || 'Mermaid could not draw this text.').slice(0, messageLimit);
  };

  const refusal = (message) => ({ ok: false, message });

  window.mermaidRenderDiagram = async (source, appearance, textLimit) => {
    const host = document.getElementById('host');
    host.replaceChildren();
    mermaid.initialize(settings(appearance, textLimit));

    // Mermaid swaps text over this size for a picture of an error: refuse it instead.
    if (source.length > textLimit) {
      return refusal('The text is over Mermaid\'s limit of ' + textLimit + ' characters.');
    }

    try {
      await mermaid.parse(source);
    } catch (error) {
      return refusal(messageOf(error));
    }

    drawings += 1;
    let drawn;
    try {
      drawn = await mermaid.render('mermaid-render-' + drawings, source);
    } catch (error) {
      return refusal(messageOf(error));
    }

    host.innerHTML = drawn.svg;
    const svg = host.querySelector('svg');
    if (!svg || svg.getAttribute('aria-roledescription') === 'error') {
      host.replaceChildren();
      return refusal('Mermaid could not draw this text.');
    }

    const box = svg.viewBox && svg.viewBox.baseVal;
    if (box && box.width > 0 && box.height > 0) {
      svg.setAttribute('width', box.width);
      svg.setAttribute('height', box.height);
    }
    svg.style.maxWidth = 'none';

    const size = svg.getBoundingClientRect();
    return { ok: true, width: Math.ceil(size.width), height: Math.ceil(size.height) };
  };

  // Starts a drawing and returns at once. The answer comes back as a message, so nothing on
  // the app's side waits on a promise that may never settle.
  window.mermaidStartDiagram = (request, source, appearance, textLimit) => {
    const reply = (answer) => {
      window.webkit.messageHandlers.mermaidRender.postMessage({ request, answer });
    };
    Promise.resolve()
      .then(() => {
        // Said before the drawing starts, so a test can tell the page is now busy with it.
        window.webkit.messageHandlers.mermaidRender.postMessage({ request, started: true });
        return window.mermaidRenderDiagram(source, appearance, textLimit);
      })
      .then(reply, (error) => reply(refusal(messageOf(error))));
  };
})();
