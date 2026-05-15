import type { Metadata } from "next";
import { Inter } from "next/font/google";
import "./globals.css";
import NetworkCanvas from "@/components/NetworkCanvas";
import Header from "@/components/Header";

const inter = Inter({ subsets: ["latin"] });

export const metadata: Metadata = {
  title: "Pipeline Matrix",
  description: "Real-time DB Telemetry",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className="dark">
      <body className={`${inter.className} bg-black text-white min-h-screen relative`}>
        <NetworkCanvas />
        <Header />
        <main className="max-w-7xl mx-auto p-6">
          {children}
        </main>
      </body>
    </html>
  );
}
