const assert = require('node:assert/strict');
const fs = require('node:fs');

class JsonNumber {
  constructor(source) {
    this.source = source;
  }
}

function normalizeParameterDefault(parameter) {
  if (!parameter || typeof parameter !== 'object' || Array.isArray(parameter)) return parameter;
  if (!Object.hasOwn(parameter, 'defaultvalue')) return parameter;
  assert.ok(!Object.hasOwn(parameter, 'defaultValue'),
    'Parameter cannot contain both defaultvalue and defaultValue.');
  const { defaultvalue, ...rest } = parameter;
  return { ...rest, defaultValue: defaultvalue };
}

function parseTemplate(text) {
  const template = JSON.parse(text, (_key, value, context) => {
    if (typeof value !== 'number') return value;
    if (!context?.source) {
      throw new Error('ARM template comparison requires Node.js 22.3 or later.');
    }
    // Preserve numeric tokens so JSON.parse cannot hide differences through rounding.
    return new JsonNumber(context.source);
  });

  assert.ok(template && Object.getPrototypeOf(template) === Object.prototype,
    'An ARM template must be a JSON object.');

  if (template.parameters && Object.getPrototypeOf(template.parameters) === Object.prototype) {
    template.parameters = Object.fromEntries(
      Object.entries(template.parameters).map(([name, parameter]) => [name, normalizeParameterDefault(parameter)])
    );
  }

  const generator = template.metadata?._generator;
  if (
    generator?.name === 'bicep' &&
    Object.keys(generator).sort().join(',') === 'name,templateHash,version' &&
    typeof generator.version === 'string' && generator.version.length > 0 &&
    typeof generator.templateHash === 'string' && generator.templateHash.length > 0
  ) {
    delete template.metadata._generator;
    if (Object.keys(template.metadata).length === 0) delete template.metadata;
  }

  return template;
}

function assertEquivalentTemplates(original, compiled) {
  assert.deepStrictEqual(parseTemplate(compiled), parseTemplate(original),
    'Compiled Bicep differs from the original ARM template.');
}

if (require.main === module) {
  try {
    const args = process.argv.slice(2);
    if (args.length !== 2) {
      throw new Error('Usage: node compare-arm-templates.cjs <original.json> <compiled.json>');
    }
    assertEquivalentTemplates(fs.readFileSync(args[0], 'utf8'), fs.readFileSync(args[1], 'utf8'));
    console.log('ARM templates match (excluding allowlisted generator metadata and parameter defaultvalue casing).');
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}

module.exports = { assertEquivalentTemplates, normalizeParameterDefault };
