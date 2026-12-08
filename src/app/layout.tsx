import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Mon-ticket | Gestion des tickets WiFi physiques",
  description: "Gestion des réceptions, distributions, ventes, versements et commissions de tickets WiFi physiques.",
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="fr">
      <body>{children}</body>
    </html>
  );
}
