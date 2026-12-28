// tf-popup.mjs — a click that changes only its own pop-up (TrBlazeUI TF-010). A time picker's AM changes the pop-up;
// the page changes on OK. The menu walk compares the page outside the menu, so AM "did nothing". For an item whose box
// is not a command menu ([role=menu], [role=menubar]), the box's own content before and after the click is compared.
// A command menu is never judged by its own content: a hover or focus class must not hide an item that does nothing.
export const boxBefore = (loc) => loc.evaluate((e) => {
  document.querySelectorAll('[data-tf-box]').forEach((x) => x.removeAttribute('data-tf-box'));
  if (e.closest('[role=menu],[role=menubar]')) return null;
  const b = e.closest('[role=dialog],[role=listbox],[popover],[data-tf-menu-open],[data-tf-state]') || e.parentElement;
  b.setAttribute('data-tf-box', '1');
  return b.innerHTML.replace(/ data-tf-box="1"/g, '');
}).catch(() => null);
export const boxAfter = (page) => page.evaluate(() => { const b = document.querySelector('[data-tf-box]'); return b && b.isConnected ? b.innerHTML : null; }).catch(() => null);
