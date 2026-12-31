import assert from 'node:assert/strict';
import { test } from 'node:test';

test('fails on purpose to prove that a failing check blocks the merge', () => {
  assert.equal(1, 2);
});
