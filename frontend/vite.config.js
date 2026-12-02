import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'
import tailwindcss from '@tailwindcss/vite'
import { resolveApiConfig } from './src/config/site.js'

// https://vite.dev/config/
export default defineConfig({
  plugins: [
    {
      name: 'validate-api-configuration',
      configResolved(config) {
        resolveApiConfig(config.env)
      },
    },
    {
      name: 'isolate-middleware-dependencies',
      config(config) {
        if (!config.server?.middlewareMode) return
        // SSR test servers must never replace the running app's optimized files.
        config.cacheDir ||= `node_modules/.vite-tests/${process.pid}`
        config.optimizeDeps = { ...config.optimizeDeps, noDiscovery: true, include: [] }
      },
    },
    react(),
    tailwindcss(),
  ],
  optimizeDeps: { include: ['recharts'] },
  server: { proxy: { '^/sitemap.xml$': 'http://127.0.0.1:8000' } },
})
