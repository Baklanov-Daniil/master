import { fileURLToPath, URL } from 'node:url'
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import { VitePWA } from 'vite-plugin-pwa'

export default defineConfig({
  plugins: [
    vue(),
    VitePWA({
      registerType: 'autoUpdate',
      manifest: {
        name: 'Нобелевские премии',
        short_name: 'Nobel',
        description: 'Лабораторная работа №5. Кеширование',
        theme_color: '#000000',
        background_color: '#f9f9f9',
        display: 'standalone'
      },
      workbox: {
        globPatterns: ['**/*.{js,css,html,ico,png,svg}'],
        
        runtimeCaching: [
          {
            urlPattern: /^https:\/\/api\.nobelprize\.org\/.*/i,
            handler: 'NetworkFirst',
            options: {
              cacheName: 'nobel-api-cache',
              expiration: {
                maxEntries: 100,
                maxAgeSeconds: 604800
              }
            }
          }
        ]
      }
    })
  ],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url))
    }
  }
})