// The browser fallback page (ARCHITECTURE.md §8.3, 01-accounts §7.4) against
// the link the server actually mails. The two are written in different
// languages in different directories, and they disagreed for a month: the
// server sent `/verify?token=` while the page looked for Firebase's old
// `oobCode=`, so every real link that reached a browser was told it "carries
// no code". This test holds them together at that seam.
import * as path from 'node:path';
import { ANDROID_PACKAGE_NAME, FIREBASE_PROJECT_ID } from '../../src/config';
import { linkFor, newToken } from '../../src/tokens';

interface VerifyPage {
  tokenOf(href: string): string | null;
  intentFor(token: string): string;
  appleLinkFor(token: string, servedFrom: string): string;
  isApple(userAgent: string): boolean;
}

// Plain JavaScript served as-is by Hosting, so it is loaded rather than imported.
// eslint-disable-next-line @typescript-eslint/no-require-imports
const page: VerifyPage = require(path.join(__dirname, '../../../public/verify/verify.js'));

describe('ARCHITECTURE §8.3 the /verify fallback page', () => {
  it('finds the token in the link the server mails', () => {
    const { raw, link } = newToken();
    expect(page.tokenOf(link)).toBe(raw);
  });

  it('finds it with other parameters around it, as a mail client may add', () => {
    const raw = newToken().raw;
    expect(page.tokenOf(`${linkFor(raw)}&lang=pa`)).toBe(raw);
    expect(page.tokenOf(`https://${FIREBASE_PROJECT_ID}.web.app/verify?lang=hi&token=${raw}`)).toBe(raw);
  });

  it('finds nothing in an address with no token, or a malformed one', () => {
    expect(page.tokenOf(`https://${FIREBASE_PROJECT_ID}.web.app/verify`)).toBeNull();
    expect(page.tokenOf(`https://${FIREBASE_PROJECT_ID}.web.app/verify?token=`)).toBeNull();
    expect(page.tokenOf(`https://${FIREBASE_PROJECT_ID}.web.app/verify?token=short`)).toBeNull();
    // The Firebase link this page was first written for is not ours any more.
    expect(page.tokenOf(`https://${FIREBASE_PROJECT_ID}.web.app/verify?oobCode=abc&mode=signIn`)).toBeNull();
  });

  it('Open in app is an intent for the app, on the host its App Link filter declares', () => {
    const raw = newToken().raw;
    expect(page.intentFor(raw)).toBe(
      `intent://${FIREBASE_PROJECT_ID}.web.app/verify?token=${raw}` +
        `#Intent;scheme=https;package=${ANDROID_PACKAGE_NAME};end`,
    );
  });

  // iOS 2026-12-12: no intent:// on an iPhone, and a Universal Link tapped on
  // its own host's page stays in Safari, so the button names the other host.
  it('on an iPhone, Open in Hazri is the same link on the app\'s other associated host', () => {
    const raw = newToken().raw;
    expect(page.appleLinkFor(raw, `${FIREBASE_PROJECT_ID}.web.app`)).toBe(
      `https://${FIREBASE_PROJECT_ID}.firebaseapp.com/verify?token=${raw}`,
    );
    expect(page.appleLinkFor(raw, `${FIREBASE_PROJECT_ID}.firebaseapp.com`)).toBe(
      `https://${FIREBASE_PROJECT_ID}.web.app/verify?token=${raw}`,
    );
    expect(page.appleLinkFor(raw, 'hazri.me')).toBe(`https://${FIREBASE_PROJECT_ID}.web.app/verify?token=${raw}`);
    expect(page.tokenOf(page.appleLinkFor(raw, 'hazri.me'))).toBe(raw);
  });

  it('knows an iPhone by its browser, and an Android phone is not one', () => {
    expect(page.isApple('Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 Version/18.1 Mobile/15E148 Safari/604.1')).toBe(true);
    expect(page.isApple('Mozilla/5.0 (Linux; Android 15; Pixel 7) AppleWebKit/537.36 Chrome/131.0 Mobile Safari/537.36')).toBe(false);
  });
});
