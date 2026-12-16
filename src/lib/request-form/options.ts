// options.ts
// Opciones del formulario: value = lo que se guarda, label = lo que se ve.
// Los value tienen que coincidir con los CHECK de la tabla requests.

export const documentTypes = [
  { value: "dni_es", label: "DNI español" },
  { value: "dni_ar", label: "DNI argentino" },
  { value: "passport", label: "Pasaporte" },
] as const;

export const services = [
  { value: "physio", label: "Fisioterapia" },
  { value: "pressotherapy", label: "Presoterapia" },
  { value: "any", label: "Cualquiera" }, // se guarda como null
] as const;

export const bodyZones = [
  { value: "head", label: "Cabeza / cara", hasSide: false },
  { value: "neck", label: "Cuello / cervicales", hasSide: false },
  { value: "shoulder", label: "Hombro", hasSide: true },
  { value: "arm_elbow", label: "Brazo / codo", hasSide: true },
  { value: "wrist_hand", label: "Muñeca / mano / dedos", hasSide: true },
  { value: "chest_ribs", label: "Pecho / costillas", hasSide: false },
  { value: "upper_back", label: "Espalda alta / dorsal", hasSide: false },
  { value: "lower_back", label: "Zona lumbar", hasSide: false },
  { value: "abdomen", label: "Abdomen", hasSide: false },
  { value: "hip_groin", label: "Cadera / ingle", hasSide: true },
  { value: "glute", label: "Glúteo", hasSide: true },
  { value: "quadriceps", label: "Muslo anterior (cuádriceps)", hasSide: true },
  {
    value: "hamstring",
    label: "Muslo posterior (isquiotibiales)",
    hasSide: true,
  },
  { value: "knee", label: "Rodilla", hasSide: true },
  { value: "calf", label: "Pierna / gemelo", hasSide: true },
  { value: "ankle", label: "Tobillo", hasSide: true },
  { value: "foot", label: "Pie", hasSide: true },
  { value: "other", label: "Otra", hasSide: false },
] as const;

export const bodySides = [
  { value: "left", label: "Izquierdo" },
  { value: "right", label: "Derecho" },
  { value: "both", label: "Ambos" },
] as const;

export const mechanisms = [
  { value: "contact", label: "Golpe o contacto" },
  {
    value: "non_contact",
    label: "Sin contacto (sprint, cambio de dirección, salto)",
  },
  { value: "overuse", label: "Sobrecarga o cansancio" },
  { value: "unknown", label: "No lo sé" },
] as const;

export const onsets = [
  { value: "last_match", label: "En el último partido" },
  { value: "this_week", label: "Esta semana" },
  { value: "one_two_weeks", label: "Hace 1–2 semanas" },
  { value: "over_two_weeks", label: "Hace más de 2 semanas" },
  { value: "chronic", label: "Es una molestia antigua" },
] as const;

export const impacts = [
  { value: "none", label: "No me limita" },
  { value: "trains_with_pain", label: "Entreno con molestias" },
  { value: "limited_training", label: "No puedo entrenar al 100 %" },
  { value: "cannot_play", label: "No puedo jugar" },
] as const;

export const minutesPlayed = [
  { value: "none", label: "No jugué" },
  { value: "under_20", label: "Menos de 20" },
  { value: "20_40", label: "20–40" },
  { value: "40_60", label: "40–60" },
  { value: "over_60", label: "Más de 60" },
] as const;
