/** @type {import('tailwindcss').Config} */
export default {
  content: ['./pb_hooks/pages/**/*.{ejs,md}'],
  theme: {
    extend: {
      colors: {
        'genesis-orange': '#F39200',
        'genesis-pink': '#F19E9E',
        'genesis-brown': '#4A2C2A',
      }
    }
  },
  daisyui: {
    themes: ['cupcake'],
  },
  plugins: [require('@tailwindcss/typography'), require('daisyui')],
}
