try {
  if (localStorage.getItem('daymark-theme') === 'light') {
    document.documentElement.dataset.theme = 'light';
  }
} catch {
  // Storage can be unavailable on local files.
}
