import type { Metadata } from "next";
import { AuthProvider } from "@/lib/auth";
import { AdminAuthGuard } from "@/components/admin/AdminAuthGuard";
import "./globals.css";

export const metadata: Metadata = {
  title: "GuestFlow - Super Admin Portal",
  description: "Platform Super Admin console for managing tenants, schemas, and infrastructure.",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" suppressHydrationWarning>
      <head>
        <script
          dangerouslySetInnerHTML={{
            __html: `
              (function() {
                try {
                  const theme = localStorage.getItem('guestflow_theme');
                  const prefersDark = window.matchMedia('(prefers-color-scheme: dark)').matches;
                  if (theme === 'dark' || (!theme && prefersDark)) {
                    document.documentElement.classList.add('dark');
                  } else {
                    document.documentElement.classList.remove('dark');
                  }
                } catch (e) {}
              })();
            `,
          }}
        />
      </head>
      <body className="antialiased min-h-screen bg-gray-50 dark:bg-charcoal-900 text-gray-900 dark:text-charcoal-100 transition-colors duration-200">
        <AuthProvider>
          <AdminAuthGuard>
            {children}
          </AdminAuthGuard>
        </AuthProvider>
      </body>
    </html>
  );
}

