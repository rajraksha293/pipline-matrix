'use client';

export default function GrafanaDashboard() {
  return (
    <div className="w-full h-[850px] relative rounded-xl overflow-hidden border border-green-500/10 bg-black/40 shadow-[0_0_30px_rgba(0,255,128,0.03)] backdrop-blur-md group">
      {/* Subtle glowing border that activates on hover */}
      <div className="absolute inset-0 pointer-events-none border border-green-500/0 group-hover:border-green-500/20 transition-colors duration-700 rounded-xl z-10" />
      
      {/* Inner shadow to blend the Grafana background with our Next.js app background */}
      <div className="absolute inset-0 pointer-events-none shadow-[inset_0_0_40px_#000] z-10" />

      <iframe
        src="http://localhost:3005/d/db-migration-pg-001/postgresql-migration-pipeline?orgId=1&kiosk=1&refresh=5s&theme=dark"
        width="100%"
        height="100%"
        frameBorder="0"
        className="absolute inset-0 w-full h-full"
        style={{ colorScheme: 'dark' }}
        title="Grafana Dashboard"
      />
    </div>
  );
}

