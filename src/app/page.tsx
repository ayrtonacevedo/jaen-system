import { HelloWorld } from "@/components/hello-world";

export default function Home() {
  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-6 p-8">
      {/* Parte estática: se genera una vez y se sirve al instante. */}
      <HelloWorld name="Citas Fisio" />
    </main>
  );
}
