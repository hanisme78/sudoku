(() => {
  const sw = navigator.serviceWorker;
  let registration;
  let checking;
  const waitForInstall = worker => new Promise((resolve, reject) => {
    const timer = setTimeout(() => finish(new Error('install timeout')), 120000);
    function finish(error) {
      clearTimeout(timer);
      worker.removeEventListener('statechange', changed);
      error ? reject(error) : resolve();
    }
    function changed() {
      if (['installed', 'activated'].includes(worker.state)) finish();
      else if (worker.state === 'redundant') finish(new Error('install failed'));
    }
    worker.addEventListener('statechange', changed);
    changed();
  });
  async function check() {
    if (!sw) return 'unsupported';
    // Local flutter run does not generate the production worker.
    if (['localhost', '127.0.0.1', '[::1]'].includes(location.hostname)) return 'unsupported';
    registration = await sw.register(new URL('sudoku-sw.js', document.baseURI), {updateViaCache: 'none'});
    await registration.update();
    if (registration.installing) await waitForInstall(registration.installing);
    return registration.waiting && sw.controller ? 'available' : 'current';
  }
  window.sudokuCheckUpdate = () => {
    if (!checking) checking = check().catch(() => 'failed').finally(() => { checking = null; });
    return checking;
  };
  window.sudokuApplyUpdate = async () => {
    const worker = registration?.waiting;
    if (!worker || !sw.controller) return false;
    return new Promise(resolve => {
      const timer = setTimeout(() => finish(false), 30000);
      function finish(ok) {
        clearTimeout(timer);
        sw.removeEventListener('controllerchange', changed);
        resolve(ok);
      }
      function changed() {
        if (sw.controller === worker) {
          finish(true);
          location.reload();
        }
      }
      sw.addEventListener('controllerchange', changed);
      worker.postMessage({type: 'SUDOKU_ACTIVATE'});
    });
  };
})();
