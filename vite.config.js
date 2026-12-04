import { defineConfig } from 'vite'
import RubyPlugin from 'vite-plugin-ruby'
import legacy from '@vitejs/plugin-legacy'

export default defineConfig({
  plugins: [
    RubyPlugin(),
    legacy({
      targets: ['defaults', 'not IE 11'],
    }),
  ],
  css: {
    preprocessorOptions: {
      scss: {
        // Bootstrap 5.3's Sass still uses @import and global functions.
        quietDeps: true,
        silenceDeprecations: ['import', 'global-builtin', 'color-functions', 'if-function'],
      },
    },
  },
})
