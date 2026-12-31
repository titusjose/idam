// Closes the note of a word (.word in style.css) with Esc, or by a press elsewhere, until it is asked for again.
const words = document.querySelectorAll('.word');
for (const w of words) for (const e of ['pointerenter', 'focusin', 'click']) w.addEventListener(e, () => w.classList.remove('shut'));
addEventListener('pointerdown', e => { for (const w of words) if (!w.contains(e.target)) w.classList.add('shut'); });
addEventListener('keydown', e => { if (e.key === 'Escape') for (const w of words) { if (w.contains(document.activeElement)) w.firstChild.focus(); w.classList.add('shut'); } });
