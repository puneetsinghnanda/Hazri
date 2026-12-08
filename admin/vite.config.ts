import { defineConfig } from 'vite';

export default defineConfig({
  build: { outDir: 'dist', sourcemap: false },
  // The Captions page reads the live scenes and the app's fonts from the
  // repository (23-live-captions LC8).
  server: { fs: { allow: ['..'] } },
});
