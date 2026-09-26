const path = require('node:path');

module.exports = {
  apps: [{
    name: 'spnf-api',
    cwd: path.resolve(__dirname, '..'),
    script: 'src/start.js',
    instances: 1,
    exec_mode: 'fork',
    watch: false,
    autorestart: true,
    max_memory_restart: '256M',
    restart_delay: 3000,
    time: true,
    env: {
      NODE_ENV: 'production',
      HOST: '127.0.0.1',
      PORT: '3100',
      ALLOW_DRAFT_CONTENT: '0',
      QUERY_LOG: '0',
    },
  }],
};
