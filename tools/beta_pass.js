// Les essais de l'export passent la porte de la bêta (web/gate.html) comme un joueur qui a déjà donné sa clé.
// Sans effet sur une page sans porte. tools/check_gate.js essaie la porte elle-même.
const { lock } = require('../web/beta.json');
module.exports = async (browser) => {
  const make = browser.newContext.bind(browser);
  browser.newContext = async (options) => {
    const context = await make(options);
    await context.addInitScript((l) => { try { localStorage.setItem('one-round-beta', l); } catch (e) { /* Cadre sans stockage. */ } }, lock);
    return context;
  };
  browser.newPage = async (options) => (await browser.newContext(options)).newPage();
  return browser;
};
