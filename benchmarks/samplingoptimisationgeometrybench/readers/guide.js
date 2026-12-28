window.MathJax = {tex: {inlineMath: [['\\(', '\\)']]}};
document.addEventListener('click', event => {
  const href = event.target.closest('a')?.getAttribute('href');
  const match = href?.match(/^(AutoSamplingTheory\/.+\.lean)#L(\d+)$/);
  if (!match) return;
  event.preventDefault();
  // Local files have opaque origins. Only a public path and line leave the frame.
  parent.postMessage({file:match[1], line:Number(match[2])}, '*');
});
