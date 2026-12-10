// Shows each page in one language: ?lang=, then the browser's, then English. Loaded in <head>,
// so the page is never painted in the three languages at once.
const LANGUAGES = ['fr', 'en', 'it'];
const asked = new URLSearchParams(location.search).get('lang');
const browser = (navigator.language || '').slice(0, 2).toLowerCase();
const language = [asked, browser].find((code) => LANGUAGES.includes(code)) ?? 'en';
document.documentElement.lang = language;
document.documentElement.dataset.lang = language;
const title = document.querySelector('title');
if (title?.dataset[language]) document.title = title.dataset[language];
