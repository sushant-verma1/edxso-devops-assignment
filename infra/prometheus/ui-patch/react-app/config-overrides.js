// Preserve the pinned Prometheus overrides, including its Jest configuration.
const upstream = require('./config-overrides.upstream.js');

function override(...args) {
  const config = upstream(...args);
  const plugins = config.plugins.filter(plugin => plugin.constructor.name === 'HtmlWebpackPlugin');
  if (plugins.length !== 1) throw new Error('Unexpected legacy HTML plugin configuration');
  // Keep template rendering and asset injection. Only omit HTML minification.
  plugins[0].options.minify = false;
  return config;
}

module.exports = Object.assign(override, upstream);
