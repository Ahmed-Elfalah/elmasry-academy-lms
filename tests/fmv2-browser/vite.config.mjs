import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';
import { fileURLToPath } from 'node:url';
const path = p => fileURLToPath(new URL(p, import.meta.url));
export default defineConfig({
  plugins: [react(), tailwindcss()],
  resolve: { alias: [
    { find: /^@\/lib\/supabase$/, replacement: path('./mock.mjs') },
    { find: /^@\/context\/useAuth$/, replacement: path('./auth.mjs') },
    { find: /^@\/context\/useLocale$/, replacement: path('./locale.mjs') },
    { find: '@', replacement: path('../../src') },
  ] },
  optimizeDeps: { exclude: ['lucide-react'] },
  server: { host: '127.0.0.1', port: 4178, strictPort: true },
});
