'use client';

import { useTables } from '@/hooks/usePipeline';
import { Database, HardDrive, Hash } from 'lucide-react';

export default function TableGrid() {
  const { tables, isLoading, isError } = useTables();

  if (isLoading) return <div className="text-green-400 font-mono animate-pulse">Analyzing schemas...</div>;
  if (isError || !tables) return <div className="text-red-400 font-mono">Failed to load schema analysis.</div>;

  return (
    <div className="bg-black/60 border border-green-500/20 p-6 rounded-lg backdrop-blur-md">
      <h2 className="text-xl font-bold text-white mb-6 uppercase tracking-wider flex items-center gap-2">
        <Database className="w-5 h-5 text-blue-400" />
        Table Telemetry
      </h2>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {tables.map((t) => (
          <div key={t.table_name} className="border border-green-500/20 bg-green-950/10 p-4 rounded hover:bg-green-950/30 transition-colors relative overflow-hidden group">
            {/* Ambient glow */}
            <div className="absolute inset-0 bg-gradient-to-br from-green-500/5 to-transparent opacity-0 group-hover:opacity-100 transition-opacity"></div>
            
            <h3 className="text-lg font-bold text-gray-200 mb-3 truncate" title={t.table_name}>
              {t.table_name}
            </h3>
            
            <div className="flex justify-between items-center text-sm font-mono">
              <div className="flex items-center gap-1 text-gray-400">
                <Hash className="w-4 h-4 text-green-400/70" />
                <span>Rows:</span>
              </div>
              <span className="text-white">{t.row_count.toLocaleString()}</span>
            </div>

            <div className="flex justify-between items-center text-sm font-mono mt-2">
              <div className="flex items-center gap-1 text-gray-400">
                <HardDrive className="w-4 h-4 text-blue-400/70" />
                <span>Size:</span>
              </div>
              <span className="text-white">{t.disk_size}</span>
            </div>
            
            {/* Decorative bottom line */}
            <div className="absolute bottom-0 left-0 h-0.5 bg-green-500/50 w-0 group-hover:w-full transition-all duration-500"></div>
          </div>
        ))}
        {tables.length === 0 && (
          <div className="col-span-full text-gray-500 italic">No tables found in public schema.</div>
        )}
      </div>
    </div>
  );
}
