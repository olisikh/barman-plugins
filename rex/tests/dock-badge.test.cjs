const { readFileSync } = require('node:fs');
const assert = require('node:assert/strict');
const { runInNewContext } = require('node:vm');
const { join } = require('node:path');

const source = readFileSync(join(__dirname, '../dock-badge.js'), 'utf8');
const rexPath = '/Applications/Rex.app';
const url = (path) => ({ URLByResolvingSymlinksInPath: { path } });
const array = (...values) => ({ count: String(values.length), objectAtIndex: (i) => values[i] });

function state({ running = true, trusted = true, items = [], dockRunning = true } = {}) {
  const dock = { AXChildren: array({ AXChildren: array(...items) }) };
  return runInNewContext(source, {
    ObjC: { import() {}, unwrap: (value) => value },
    Ref: () => [],
    $: {
      NSRunningApplication: {
        runningApplicationsWithBundleIdentifier(id) {
          if (id === 'com.superlogical.rex') return running ? array({ bundleURL: url(rexPath) }) : array();
          assert.equal(id, 'com.apple.dock');
          assert.ok(trusted && running);
          return dockRunning ? array({ processIdentifier: 1 }) : array();
        },
      },
      AXIsProcessTrusted: () => trusted,
      AXUIElementCreateSystemWide() {},
      AXUIElementSetMessagingTimeout() {},
      AXUIElementCreateApplication: () => dock,
      kAXErrorAttributeUnsupported: '-25205',
      kAXErrorNoValue: '-25212',
      AXUIElementCopyAttributeValue(element, key, result) {
        const value = element[key];
        if (typeof value === 'number') return value;
        if (value === undefined) return -25212;
        result[0] = value;
        return 0;
      },
    },
  });
}

const rex = (label) => ({ AXURL: url(rexPath), AXStatusLabel: label });
const otherApp = { AXURL: url('/Applications/Other.app'), AXStatusLabel: '21' };

assert.equal(state({ running: false, trusted: false }), 'clear');
assert.equal(state({ trusted: false }), 'unavailable');
assert.equal(state({ dockRunning: false }), 'unavailable');
assert.equal(state({ items: [otherApp] }), 'unavailable');
assert.equal(state({ items: [otherApp, rex(undefined)] }), 'clear');
assert.equal(state({ items: [rex(-25205)] }), 'clear');
assert.equal(state({ items: [rex('0')] }), 'clear');
assert.equal(state({ items: [rex('  ')] }), 'clear');
assert.equal(state({ items: [rex('2')] }), 'unread');
assert.equal(state({ items: [rex(-25204)] }), 'unavailable');
assert.equal(state({ items: [rex(-25204), rex('1')] }), 'unread');
console.log('Rex Dock badge tests passed');
