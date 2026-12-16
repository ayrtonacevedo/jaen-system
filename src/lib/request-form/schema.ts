// schema.ts
// Reglas del formulario. Se usan en el navegador y en el servidor.
import { z } from "zod";

import {
  bodySides,
  bodyZones,
  documentTypes,
  impacts,
  mechanisms,
  minutesPlayed,
  onsets,
  services,
} from "./options";

// Saca solo los value de una lista de opciones.
function values<T extends string>(options: readonly { value: T }[]): T[] {
  return options.map((option) => option.value);
}

// "12.345.678-a" → "12345678A"
function normalizeDocument(value: string) {
  return value.replace(/[^a-z0-9]/gi, "").toUpperCase();
}

// La letra del DNI español sale del resto de dividir el número entre 23.
function hasValidDniLetter(dni: string) {
  const letters = "TRWAGMYFPDXBNJZSQVHLCKE";
  return dni.at(-1) === letters[Number(dni.slice(0, 8)) % 23];
}

export const requestSchema = z
  .object({
    // 1. Quién es
    firstName: z.string().trim().min(1, "Escribe tu nombre").max(80),
    lastName: z.string().trim().min(1, "Escribe tus apellidos").max(80),
    documentType: z.enum(values(documentTypes), "Elige el tipo de documento"),
    documentId: z.string().transform(normalizeDocument),
    divisionId: z.uuid("Elige tu equipo"),

    // 2. Qué pide
    service: z.enum(values(services), "Elige qué necesitas"),

    // 3. La molestia
    bodyZone: z.enum(values(bodyZones), "Elige la zona del cuerpo"),
    bodySide: z.enum(values(bodySides)).optional(),
    description: z
      .string()
      .trim()
      .max(1000, "Máximo 1000 caracteres")
      .optional(),
    mechanism: z.enum(values(mechanisms)).optional(),
    onset: z.enum(values(onsets)).optional(),
    painLevel: z.number().int().min(0).max(10).optional(),
    impact: z.enum(values(impacts)).optional(),
    minutesPlayed: z.enum(values(minutesPlayed)).optional(),

    // 4. Cuándo puede: "2026-12-21 19:30"
    slots: z
      .array(z.string().regex(/^\d{4}-\d{2}-\d{2} \d{2}:(00|30)$/))
      .max(50),
    availableMidweek: z.boolean("Indica si podrías venir miércoles o jueves"),

    // 5. Consentimiento
    consent: z.literal(true, "Tienes que aceptar el uso de tus datos"),
  })
  // Reglas que dependen de varios campos a la vez.
  .superRefine((data, ctx) => {
    const addError = (field: keyof typeof data, message: string) =>
      ctx.addIssue({ code: "custom", path: [field], message });

    // Documento, según su tipo
    if (data.documentType === "dni_es") {
      if (!/^\d{8}[A-Z]$/.test(data.documentId)) {
        addError("documentId", "El DNI español tiene 8 números y una letra");
      } else if (!hasValidDniLetter(data.documentId)) {
        addError(
          "documentId",
          "La letra no corresponde a ese número. Revísalo",
        );
      }
    }
    if (data.documentType === "dni_ar" && !/^\d{7,8}$/.test(data.documentId)) {
      addError("documentId", "El DNI argentino tiene 7 u 8 números");
    }
    if (
      data.documentType === "passport" &&
      !/^[A-Z0-9]{5,20}$/.test(data.documentId)
    ) {
      addError("documentId", "Revisa el número de pasaporte");
    }

    // Lado, solo en las zonas que lo tienen
    const zone = bodyZones.find((option) => option.value === data.bodyZone);
    if (zone?.hasSide && !data.bodySide) {
      addError("bodySide", "Elige el lado");
    }
    if (zone && !zone.hasSide && data.bodySide) {
      addError("bodySide", "Esta zona no lleva lado");
    }

    // Preguntas de lesión: obligatorias salvo en presoterapia
    if (data.service !== "pressotherapy") {
      if (!data.description) addError("description", "Cuéntanos qué te pasa");
      if (!data.mechanism) addError("mechanism", "Elige cómo ocurrió");
      if (!data.onset) addError("onset", "Elige desde cuándo");
      if (data.painLevel === undefined)
        addError("painLevel", "Indica el dolor de 0 a 10");
      if (!data.impact) addError("impact", "Elige una opción");
      if (!data.minutesPlayed) addError("minutesPlayed", "Elige una opción");
    }
  });

// Lo que escribe el jugador, y los datos ya limpios.
export type RequestFormInput = z.input<typeof requestSchema>;
export type RequestFormData = z.output<typeof requestSchema>;
