#!/usr/bin/env node
// Runs before `firebase deploy --only hosting:public` (firebase.json predeploy).
//
// A hosting deploy replaces the whole website with the `public/` folder of the
// checkout it runs from. Deployed from a branch that is behind `main`, it takes
// down every page `main` added since: on 2026-12-14 the competition invite page
// (https://hazri.me/competition, linked from every invite) went live and then
// back to "There is nothing at this address" after a later deploy from an older
// checkout. So the deploy is refused unless this checkout contains origin/main.
const { execSync } = require('child_process');

function git(args) {
  return execSync(`git ${args}`, { stdio: ['ignore', 'pipe', 'pipe'] }).toString().trim();
}

try {
  git('fetch --quiet origin main');
} catch (e) {
  console.error('Could not fetch origin/main to check this checkout. Check the connection and try again.');
  process.exit(1);
}

let contains = true;
try {
  git('merge-base --is-ancestor origin/main HEAD');
} catch (e) {
  contains = false;
}

if (!contains) {
  const branch = git('rev-parse --abbrev-ref HEAD');
  console.error('');
  console.error(`Refusing to deploy the website: this checkout (${branch}) is missing commits on main.`);
  console.error('A hosting deploy replaces the whole site, so pages added on main would go offline.');
  console.error('Run:  git checkout main  &&  git pull   then deploy again.');
  console.error('');
  process.exit(1);
}
console.log('Website deploy check: this checkout contains origin/main.');
