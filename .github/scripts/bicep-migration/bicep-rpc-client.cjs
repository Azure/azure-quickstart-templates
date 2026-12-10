const { spawn } = require('node:child_process');

function createBicepRpcClient(bicep) {
  const proc = spawn(bicep, ['jsonrpc', '--stdio'], { stdio: ['pipe', 'pipe', 'pipe'] });
  let buffer = Buffer.alloc(0);
  let stderr = '';
  let nextId = 1;
  let closed = false;
  const pending = new Map();

  function failAll(error) {
    for (const { reject } of pending.values()) reject(error);
    pending.clear();
  }

  proc.stderr.on('data', chunk => { stderr += chunk.toString('utf8'); });
  proc.on('error', error => {
    closed = true;
    failAll(error);
  });
  proc.on('close', (code, signal) => {
    closed = true;
    if (pending.size > 0) {
      failAll(new Error(
        `Bicep JSON-RPC server exited unexpectedly (code=${code}, signal=${signal}).\n${stderr}`
      ));
    }
  });
  proc.stdout.on('data', chunk => {
    buffer = Buffer.concat([buffer, chunk]);
    while (true) {
      const headerEnd = buffer.indexOf('\r\n\r\n');
      if (headerEnd === -1) break;
      const header = buffer.slice(0, headerEnd).toString('ascii');
      const match = header.match(/Content-Length:\s*(\d+)/i);
      if (!match) {
        failAll(new Error(`Malformed JSON-RPC header: ${header}`));
        return;
      }
      const length = Number(match[1]);
      const bodyStart = headerEnd + 4;
      if (buffer.length < bodyStart + length) break;
      const body = buffer.slice(bodyStart, bodyStart + length).toString('utf8');
      buffer = buffer.slice(bodyStart + length);
      const message = JSON.parse(body);
      if (message.id !== undefined && pending.has(message.id)) {
        const { resolve, reject } = pending.get(message.id);
        pending.delete(message.id);
        if (message.error) {
          reject(new Error(message.error.message || JSON.stringify(message.error)));
        } else {
          resolve(message.result);
        }
      }
    }
  });

  function request(method, params) {
    if (closed) return Promise.reject(new Error('Bicep JSON-RPC server is closed.'));
    const id = nextId++;
    const payload = Buffer.from(JSON.stringify({ jsonrpc: '2.0', id, method, params }), 'utf8');
    const frame = Buffer.concat([Buffer.from(`Content-Length: ${payload.length}\r\n\r\n`, 'ascii'), payload]);
    return new Promise((resolve, reject) => {
      pending.set(id, { resolve, reject });
      proc.stdin.write(frame);
    });
  }

  function close() {
    closed = true;
    if (!proc.killed) {
      proc.stdin.end();
      proc.kill();
    }
  }

  return { request, close };
}

module.exports = { createBicepRpcClient };
