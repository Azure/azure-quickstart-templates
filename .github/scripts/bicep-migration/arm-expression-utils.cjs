const assert = require('node:assert/strict');

const RUNTIME_FUNCTIONS = new Set(['reference', 'environment', 'utcnow', 'newguid']);
const PURE_COMBINATORS = new Set([
  'add', 'and', 'base64', 'bool', 'coalesce', 'concat', 'contains', 'createarray',
  'createobject', 'div', 'empty', 'endswith', 'equals', 'extensionresourceid', 'first',
  'format', 'greater', 'greaterorequals', 'if', 'indexof', 'int', 'intersection', 'items',
  'join', 'json', 'last', 'lastindexof', 'length', 'less', 'lessorequals', 'max', 'min',
  'mod', 'mul', 'not', 'or', 'padleft', 'padright', 'replace', 'resourceid', 'skip',
  'split', 'startswith', 'string', 'sub', 'subscriptionresourceid', 'substring', 'take',
  'tenantresourceid', 'tolower', 'toupper', 'trim', 'union', 'uri', 'uricomponent',
  'uricomponenttostring'
]);

function isRuntimeFunction(name) {
  const lower = name.toLowerCase();
  return RUNTIME_FUNCTIONS.has(lower) || /^list[a-z0-9_]*$/.test(lower);
}

function tokenize(source) {
  const tokens = [];
  let i = 0;
  while (i < source.length) {
    const ch = source[i];
    if (/\s/.test(ch)) {
      i++;
      continue;
    }
    if (ch === "'") {
      let value = '';
      i++;
      let closed = false;
      while (i < source.length) {
        if (source[i] === "'") {
          if (source[i + 1] === "'") {
            value += "'";
            i += 2;
          } else {
            i++;
            closed = true;
            break;
          }
        } else {
          value += source[i++];
        }
      }
      assert.ok(closed, `Unterminated string literal in ARM expression: [${source}]`);
      tokens.push({ type: 'string', value });
      continue;
    }
    if (/[0-9]/.test(ch) || (ch === '-' && /[0-9]/.test(source[i + 1] ?? ''))) {
      let start = i++;
      while (i < source.length && /[0-9.]/.test(source[i])) i++;
      tokens.push({ type: 'number', value: source.slice(start, i) });
      continue;
    }
    if (/[A-Za-z_]/.test(ch)) {
      let start = i++;
      while (i < source.length && /[A-Za-z0-9_]/.test(source[i])) i++;
      tokens.push({ type: 'ident', value: source.slice(start, i) });
      continue;
    }
    if ('(),.[]:?'.includes(ch)) {
      tokens.push({ type: 'punct', value: ch });
      i++;
      continue;
    }
    throw new Error(`Unsupported character "${ch}" in ARM expression: [${source}]`);
  }
  return tokens;
}

function parseExpression(source) {
  const tokens = tokenize(source);
  let pos = 0;

  function peek() {
    return tokens[pos];
  }

  function consume(type, value) {
    const tok = tokens[pos++];
    assert.ok(tok && tok.type === type && (value === undefined || tok.value === value),
      `Unexpected token in ARM expression: [${source}]`);
    return tok;
  }

  function parsePrimary() {
    const tok = peek();
    assert.ok(tok, `Unexpected end of ARM expression: [${source}]`);
    if (tok.type === 'string') {
      pos++;
      return { kind: 'string', value: tok.value };
    }
    if (tok.type === 'number') {
      pos++;
      return { kind: 'number', value: tok.value };
    }
    if (tok.type === 'ident') {
      pos++;
      const lower = tok.value.toLowerCase();
      if (peek()?.type === 'punct' && peek().value === '(') {
        consume('punct', '(');
        const args = [];
        if (!(peek()?.type === 'punct' && peek().value === ')')) {
          while (true) {
            args.push(parsePostfix());
            if (peek()?.type === 'punct' && peek().value === ',') {
              pos++;
            } else {
              break;
            }
          }
        }
        consume('punct', ')');
        return { kind: 'call', name: tok.value, args };
      }
      if (lower === 'true' || lower === 'false' || lower === 'null') {
        return { kind: 'literal', value: lower };
      }
      throw new Error(`Unsupported bare identifier "${tok.value}" in ARM expression: [${source}]`);
    }
    throw new Error(`Unexpected token "${tok.value}" in ARM expression: [${source}]`);
  }

  function parsePostfix() {
    let node = parsePrimary();
    while (peek()) {
      if (peek().type === 'punct' && peek().value === '.') {
        pos++;
        const prop = consume('ident').value;
        node = { kind: 'member', object: node, property: prop };
      } else if (peek().type === 'punct' && peek().value === '[') {
        pos++;
        const index = parsePostfix();
        consume('punct', ']');
        node = { kind: 'index', object: node, index };
      } else {
        break;
      }
    }
    return node;
  }

  const ast = parsePostfix();
  assert.equal(pos, tokens.length, `Trailing tokens in ARM expression: [${source}]`);
  return ast;
}

function expandFormat(args) {
  if (args.length < 1 || args[0].kind !== 'string') return null;
  const template = args[0].value;
  const parts = [];
  let literal = '';
  let i = 0;
  while (i < template.length) {
    if (template[i] === '{' && template[i + 1] === '{') {
      literal += '{';
      i += 2;
    } else if (template[i] === '}' && template[i + 1] === '}') {
      literal += '}';
      i += 2;
    } else if (template[i] === '{') {
      const close = template.indexOf('}', i + 1);
      if (close === -1) return null;
      const spec = template.slice(i + 1, close);
      if (!/^\d+$/.test(spec)) return null;
      const argIndex = Number(spec) + 1;
      if (argIndex >= args.length) return null;
      if (literal.length > 0) {
        parts.push({ kind: 'string', value: literal });
        literal = '';
      }
      parts.push(args[argIndex]);
      i = close + 1;
    } else {
      literal += template[i++];
    }
  }
  if (literal.length > 0) parts.push({ kind: 'string', value: literal });
  return parts;
}

function canonicalizeNode(node, normalizeResourceId, state) {
  if (node.kind === 'string') {
    return { kind: 'string', value: normalizeResourceId(node.value) };
  }
  if (node.kind === 'number' || node.kind === 'literal') return node;
  if (node.kind === 'member') {
    const object = canonicalizeNode(node.object, normalizeResourceId, state);
    const isEnvironmentAccess =
      (object.kind === 'call' && object.name === 'environment') ||
      (object.kind === 'member' && object.object.kind === 'call' && object.object.name === 'environment');
    return {
      kind: 'member',
      object,
      property: isEnvironmentAccess ? node.property.toLowerCase() : node.property
    };
  }
  if (node.kind === 'index') {
    return {
      kind: 'index',
      object: canonicalizeNode(node.object, normalizeResourceId, state),
      index: canonicalizeNode(node.index, normalizeResourceId, state)
    };
  }
  if (node.kind === 'call') {
    const lower = node.name.toLowerCase();
    if ((lower === 'true' || lower === 'false') && node.args.length === 0) {
      return { kind: 'literal', value: lower };
    }
    if (isRuntimeFunction(lower)) {
      state.hasRuntime = true;
    } else if (!PURE_COMBINATORS.has(lower)) {
      throw new Error(`Disallowed unresolved function "${node.name}" in snapshot expression.`);
    }
    const args = node.args.map(arg => canonicalizeNode(arg, normalizeResourceId, state));
    if (lower === 'format') {
      const expanded = expandFormat(args);
      if (expanded) {
        return canonicalizeConcat(expanded);
      }
    }
    if (lower === 'concat') {
      return canonicalizeConcat(args);
    }
    return { kind: 'call', name: lower, args };
  }
  throw new Error(`Unsupported AST node kind: ${node.kind}`);
}

function canonicalizeConcat(args) {
  const flat = [];
  for (const arg of args) {
    if (arg.kind === 'call' && arg.name === 'concat') {
      flat.push(...arg.args);
    } else {
      flat.push(arg);
    }
  }
  const merged = [];
  for (const arg of flat) {
    if (arg.kind === 'string' && arg.value === '') continue;
    const prev = merged.at(-1);
    if (prev && prev.kind === 'string' && arg.kind === 'string') {
      prev.value += arg.value;
    } else {
      merged.push(arg.kind === 'string' ? { kind: 'string', value: arg.value } : arg);
    }
  }
  if (merged.length === 0) return { kind: 'string', value: '' };
  if (merged.length === 1) return merged[0];
  return { kind: 'call', name: 'concat', args: merged };
}

function serializeNode(node) {
  if (node.kind === 'string') return `'${node.value.replaceAll("'", "''")}'`;
  if (node.kind === 'number' || node.kind === 'literal') return node.value;
  if (node.kind === 'member') return `${serializeNode(node.object)}.${node.property}`;
  if (node.kind === 'index') return `${serializeNode(node.object)}[${serializeNode(node.index)}]`;
  if (node.kind === 'call') return `${node.name}(${node.args.map(serializeNode).join(', ')})`;
  throw new Error(`Cannot serialize AST node kind: ${node.kind}`);
}

function collectEscapedLiterals(value, found = new Set()) {
  if (typeof value === 'string' && value.startsWith('[[')) {
    found.add(value.slice(1));
  } else if (Array.isArray(value)) {
    for (const item of value) collectEscapedLiterals(item, found);
  } else if (value && typeof value === 'object') {
    for (const child of Object.values(value)) collectEscapedLiterals(child, found);
  }
  return found;
}

function canonicalizeRuntimeExpression(value, normalizeResourceId, escapedLiterals = new Set()) {
  assert.ok(typeof value === 'string' && value.startsWith('[') && value.endsWith(']'),
    `Expected bracketed ARM expression, got: ${value}`);
  assert.ok(!escapedLiterals.has(value),
    `Snapshot expression collides with an escaped template literal: ${value}`);
  const inner = value.slice(1, -1);
  const ast = parseExpression(inner);
  const state = { hasRuntime: false };
  const canonical = canonicalizeNode(ast, normalizeResourceId, state);
  assert.ok(state.hasRuntime,
    `Snapshot contains an unresolved expression without an allowed runtime function: ${value}`);
  return `[${serializeNode(canonical)}]`;
}

function canonicalizeDefaultNode(node) {
  if (node.kind === 'string' || node.kind === 'number' || node.kind === 'literal') return node;
  if (node.kind === 'member') {
    return {
      kind: 'member',
      object: canonicalizeDefaultNode(node.object),
      property: node.property
    };
  }
  if (node.kind === 'index') {
    return {
      kind: 'index',
      object: canonicalizeDefaultNode(node.object),
      index: canonicalizeDefaultNode(node.index)
    };
  }
  if (node.kind === 'call') {
    const lower = node.name.toLowerCase();
    if ((lower === 'true' || lower === 'false') && node.args.length === 0) {
      return { kind: 'literal', value: lower };
    }
    const args = node.args.map(canonicalizeDefaultNode);
    if (lower === 'format') {
      const expanded = expandFormat(args);
      if (expanded) return canonicalizeConcat(expanded);
    }
    if (lower === 'concat') {
      return canonicalizeConcat(args);
    }
    return { kind: 'call', name: lower, args };
  }
  throw new Error(`Unsupported AST node kind: ${node.kind}`);
}

function canonicalizeParameterDefaultExpression(value) {
  if (typeof value !== 'string' || !value.startsWith('[') || value.startsWith('[[') || !value.endsWith(']')) {
    return value;
  }
  const ast = parseExpression(value.slice(1, -1));
  return `[${serializeNode(canonicalizeDefaultNode(ast))}]`;
}

module.exports = {
  canonicalizeParameterDefaultExpression,
  canonicalizeRuntimeExpression,
  collectEscapedLiterals,
  isRuntimeFunction,
  parseExpression
};
