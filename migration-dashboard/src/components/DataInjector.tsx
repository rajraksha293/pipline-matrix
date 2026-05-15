'use client';

import { useState } from 'react';
import { seedData } from '@/hooks/usePipeline';
import { Zap, Users, Package, ShoppingCart, Loader2 } from 'lucide-react';

export default function DataInjector() {
  const [loadingType, setLoadingType] = useState<string | null>(null);
  const [message, setMessage] = useState<{ text: string, isError: boolean } | null>(null);

  const handleInject = async (type: 'users' | 'products' | 'orders', count: number) => {
    setLoadingType(type);
    setMessage(null);
    try {
      const res = await seedData(type, count);
      setMessage({ text: res.message, isError: false });
    } catch (err: any) {
      setMessage({ text: err.message || 'Injection failed', isError: true });
    } finally {
      setLoadingType(null);
      // Clear message after 3 seconds
      setTimeout(() => setMessage(null), 3000);
    }
  };

  return (
    <div className="bg-black/60 border border-purple-500/30 p-6 rounded-lg backdrop-blur-md relative overflow-hidden">
      {/* Decorative background element */}
      <div className="absolute top-0 right-0 p-8 opacity-5 pointer-events-none">
        <Zap className="w-32 h-32 text-purple-500" />
      </div>

      <h2 className="text-xl font-bold text-white mb-6 uppercase tracking-wider flex items-center gap-2">
        <Zap className="w-5 h-5 text-purple-400" />
        Data Injector
      </h2>

      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        {/* Inject Users */}
        <button
          onClick={() => handleInject('users', 50)}
          disabled={loadingType !== null}
          className="group relative flex items-center justify-center gap-2 border border-purple-500/40 bg-purple-950/20 hover:bg-purple-900/40 text-purple-100 p-4 rounded transition-all disabled:opacity-50 disabled:cursor-not-allowed overflow-hidden"
        >
          <div className="absolute inset-0 bg-gradient-to-r from-purple-500/0 via-purple-500/10 to-purple-500/0 -translate-x-full group-hover:animate-[shimmer_1.5s_infinite]"></div>
          {loadingType === 'users' ? <Loader2 className="w-5 h-5 animate-spin" /> : <Users className="w-5 h-5 text-purple-400" />}
          <span className="font-mono tracking-wide">Inject 50 Users</span>
        </button>

        {/* Inject Products */}
        <button
          onClick={() => handleInject('products', 20)}
          disabled={loadingType !== null}
          className="group relative flex items-center justify-center gap-2 border border-blue-500/40 bg-blue-950/20 hover:bg-blue-900/40 text-blue-100 p-4 rounded transition-all disabled:opacity-50 disabled:cursor-not-allowed overflow-hidden"
        >
          <div className="absolute inset-0 bg-gradient-to-r from-blue-500/0 via-blue-500/10 to-blue-500/0 -translate-x-full group-hover:animate-[shimmer_1.5s_infinite]"></div>
          {loadingType === 'products' ? <Loader2 className="w-5 h-5 animate-spin" /> : <Package className="w-5 h-5 text-blue-400" />}
          <span className="font-mono tracking-wide">Inject 20 Products</span>
        </button>

        {/* Inject Orders */}
        <button
          onClick={() => handleInject('orders', 10)}
          disabled={loadingType !== null}
          className="group relative flex items-center justify-center gap-2 border border-green-500/40 bg-green-950/20 hover:bg-green-900/40 text-green-100 p-4 rounded transition-all disabled:opacity-50 disabled:cursor-not-allowed overflow-hidden"
        >
          <div className="absolute inset-0 bg-gradient-to-r from-green-500/0 via-green-500/10 to-green-500/0 -translate-x-full group-hover:animate-[shimmer_1.5s_infinite]"></div>
          {loadingType === 'orders' ? <Loader2 className="w-5 h-5 animate-spin" /> : <ShoppingCart className="w-5 h-5 text-green-400" />}
          <span className="font-mono tracking-wide">Simulate 10 Orders</span>
        </button>
      </div>

      {message && (
        <div className={`mt-4 p-3 rounded font-mono text-sm border ${message.isError ? 'bg-red-950/30 border-red-500/30 text-red-400' : 'bg-green-950/30 border-green-500/30 text-green-400'} animate-in fade-in slide-in-from-top-2`}>
          {message.text}
        </div>
      )}
    </div>
  );
}
