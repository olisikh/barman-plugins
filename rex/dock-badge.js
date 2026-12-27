ObjC.import('AppKit');
ObjC.import('ApplicationServices');

const rexBundleId = 'com.superlogical.rex';

function attribute(element, name) {
  const value = Ref();
  const error = Number($.AXUIElementCopyAttributeValue(element, name, value));
  return { error, value: error === 0 ? value[0] : null };
}

function children(element) {
  const { value } = attribute(element, 'AXChildren');
  const result = [];
  if (value) {
    for (let i = 0; i < Number(value.count); i++) result.push(value.objectAtIndex(i));
  }
  return result;
}

function appPath(url) {
  return ObjC.unwrap(url.URLByResolvingSymlinksInPath.path);
}

function badgeState(item) {
  const { error, value } = attribute(item, 'AXStatusLabel');
  if (error === 0) {
    const label = String(ObjC.unwrap(value) ?? '').trim();
    return label !== '' && label !== '0' ? 'unread' : 'clear';
  }
  if (error === Number($.kAXErrorNoValue) || error === Number($.kAXErrorAttributeUnsupported)) {
    return 'clear';
  }
  return 'unavailable';
}

function dockBadge() {
  const rex = $.NSRunningApplication.runningApplicationsWithBundleIdentifier(rexBundleId);
  if (Number(rex.count) === 0) return 'clear';
  if (!$.AXIsProcessTrusted()) return 'unavailable';

  const paths = new Set();
  for (let i = 0; i < Number(rex.count); i++) {
    paths.add(appPath(rex.objectAtIndex(i).bundleURL));
  }

  const runningDock = $.NSRunningApplication.runningApplicationsWithBundleIdentifier('com.apple.dock');
  if (Number(runningDock.count) === 0) return 'unavailable';

  // Bound calls to Dock even if its accessibility server is unresponsive.
  $.AXUIElementSetMessagingTimeout($.AXUIElementCreateSystemWide(), 0.25);
  const dock = $.AXUIElementCreateApplication(runningDock.objectAtIndex(0).processIdentifier);
  let found = false;
  let failed = false;
  for (const list of children(dock)) {
    for (const item of children(list)) {
      const { value: url } = attribute(item, 'AXURL');
      if (!url || !paths.has(appPath(url))) continue;
      found = true;

      const state = badgeState(item);
      if (state === 'unread') return state;
      if (state === 'unavailable') failed = true;
    }
  }
  return found && !failed ? 'clear' : 'unavailable';
}

dockBadge();
