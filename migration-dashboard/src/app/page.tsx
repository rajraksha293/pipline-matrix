import MigrationTimeline from "@/components/MigrationTimeline";
import TableGrid from "@/components/TableGrid";
import DataInjector from "@/components/DataInjector";
import GrafanaDashboard from "@/components/GrafanaDashboard";

export default function Home() {
  return (
    <div className="flex flex-col gap-6 mt-6">
      {/* Full Width: Grafana Dashboard (Moved to top) */}
      <div className="w-full">
        <GrafanaDashboard />
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6">
        {/* Left Column: Migrations */}
        <div className="xl:col-span-5 flex flex-col gap-6">
          <MigrationTimeline />
        </div>

        {/* Right Column: Injector + Tables */}
        <div className="xl:col-span-7 flex flex-col gap-6">
          <DataInjector />
          <TableGrid />
        </div>
      </div>
    </div>
  );
}


