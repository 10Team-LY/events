import type { Config } from "tailwindcss";

const config: Config = {
  darkMode: "class",
  content: [
    "./pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./components/**/*.{js,ts,jsx,tsx,mdx}",
    "./app/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        background: "var(--background)",
        foreground: "var(--foreground)",
        // GuestFlow Facebook dark mode design tokens
        charcoal: {
          50: "#F7F8F9",
          100: "#E4E6EB",
          200: "#B0B3B8",
          300: "#8A8D91",
          700: "#3E4042",
          800: "#3A3B3C",
          850: "#242526",
          900: "#18191A",
          950: "#0D0E0F",
        },
        brand: {
          50: "#F5F3FF",
          100: "#EDE9FE",
          200: "#DDD6FE",
          300: "#C4B5FD",
          400: "#A78BFA",
          500: "#8B6BF7",
          600: "#7C3AED",
          700: "#6D28D9",
          800: "#5B21B6",
          900: "#4C1D95",
        },
      },
      borderRadius: {
        card: "16px",
      },
      boxShadow: {
        card: "0 2px 12px -2px rgba(0, 0, 0, 0.08)",
        "card-dark": "0 2px 16px -2px rgba(0, 0, 0, 0.4)",
      },
    },
  },
  plugins: [],
};

export default config;

