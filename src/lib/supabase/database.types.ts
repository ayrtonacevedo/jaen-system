export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "14.18"
  }
  graphql_public: {
    Tables: {
      [_ in never]: never
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      graphql: {
        Args: {
          extensions?: Json
          operationName?: string
          query?: string
          variables?: Json
        }
        Returns: Json
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
  public: {
    Tables: {
      appointments: {
        Row: {
          cancellation_reason: string | null
          created_at: string
          first_slot: number
          id: string
          referral_reason: string | null
          request_id: string
          shift_id: string
          slot_count: number
          status: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          cancellation_reason?: string | null
          created_at?: string
          first_slot: number
          id?: string
          referral_reason?: string | null
          request_id: string
          shift_id: string
          slot_count?: number
          status?: string
          updated_at?: string
        }
        Update: {
          cancellation_reason?: string | null
          created_at?: string
          first_slot?: number
          id?: string
          referral_reason?: string | null
          request_id?: string
          shift_id?: string
          slot_count?: number
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "appointments_request_id_fkey"
            columns: ["request_id"]
            isOneToOne: false
            referencedRelation: "request_scores"
            referencedColumns: ["request_id"]
          },
          {
            foreignKeyName: "appointments_request_id_fkey"
            columns: ["request_id"]
            isOneToOne: false
            referencedRelation: "requests"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "appointments_shift_id_fkey"
            columns: ["shift_id"]
            isOneToOne: false
            referencedRelation: "shifts"
            referencedColumns: ["id"]
          },
        ]
      }
      assessments: {
        Row: {
          appointment_id: string
          created_at: string
          fitness: string
          follow_up: string
          notes: string
          recommendations: string | null
          treatment: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          appointment_id: string
          created_at?: string
          fitness: string
          follow_up: string
          notes: string
          recommendations?: string | null
          treatment: string
          updated_at?: string
        }
        Update: {
          appointment_id?: string
          created_at?: string
          fitness?: string
          follow_up?: string
          notes?: string
          recommendations?: string | null
          treatment?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "assessments_appointment_id_fkey"
            columns: ["appointment_id"]
            isOneToOne: true
            referencedRelation: "appointments"
            referencedColumns: ["id"]
          },
        ]
      }
      branches: {
        Row: {
          code: string
          created_at: string
          id: string
          name: string
        }
        ComputedFields: never
        Insert: {
          code: string
          created_at?: string
          id?: string
          name: string
        }
        Update: {
          code?: string
          created_at?: string
          id?: string
          name?: string
        }
        Relationships: []
      }
      coach_submissions: {
        Row: {
          branch_id: string
          id: string
          note: string | null
          submitted_at: string
          week_id: string
        }
        ComputedFields: never
        Insert: {
          branch_id: string
          id?: string
          note?: string | null
          submitted_at?: string
          week_id: string
        }
        Update: {
          branch_id?: string
          id?: string
          note?: string | null
          submitted_at?: string
          week_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "coach_submissions_branch_id_fkey"
            columns: ["branch_id"]
            isOneToOne: false
            referencedRelation: "branches"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "coach_submissions_week_id_fkey"
            columns: ["week_id"]
            isOneToOne: false
            referencedRelation: "weeks"
            referencedColumns: ["id"]
          },
        ]
      }
      divisions: {
        Row: {
          active: boolean
          branch_id: string
          created_at: string
          id: string
          name: string
          sort_order: number
        }
        ComputedFields: never
        Insert: {
          active?: boolean
          branch_id: string
          created_at?: string
          id?: string
          name: string
          sort_order?: number
        }
        Update: {
          active?: boolean
          branch_id?: string
          created_at?: string
          id?: string
          name?: string
          sort_order?: number
        }
        Relationships: [
          {
            foreignKeyName: "divisions_branch_id_fkey"
            columns: ["branch_id"]
            isOneToOne: false
            referencedRelation: "branches"
            referencedColumns: ["id"]
          },
        ]
      }
      players: {
        Row: {
          branch_id: string
          created_at: string
          division_id: string
          document_id: string
          document_type: string
          first_name: string
          id: string
          last_name: string
        }
        ComputedFields: never
        Insert: {
          branch_id: string
          created_at?: string
          division_id: string
          document_id: string
          document_type: string
          first_name: string
          id?: string
          last_name: string
        }
        Update: {
          branch_id?: string
          created_at?: string
          division_id?: string
          document_id?: string
          document_type?: string
          first_name?: string
          id?: string
          last_name?: string
        }
        Relationships: [
          {
            foreignKeyName: "players_branch_id_fkey"
            columns: ["branch_id"]
            isOneToOne: false
            referencedRelation: "branches"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "players_division_matches_branch"
            columns: ["division_id", "branch_id"]
            isOneToOne: false
            referencedRelation: "divisions"
            referencedColumns: ["id", "branch_id"]
          },
        ]
      }
      priority_weights: {
        Row: {
          answer: string
          criterion: string
          points: number
        }
        ComputedFields: never
        Insert: {
          answer: string
          criterion: string
          points?: number
        }
        Update: {
          answer?: string
          criterion?: string
          points?: number
        }
        Relationships: []
      }
      professionals: {
        Row: {
          active: boolean
          can_refer: boolean
          created_at: string
          id: string
          label: string
          sort_order: number
        }
        ComputedFields: never
        Insert: {
          active?: boolean
          can_refer?: boolean
          created_at?: string
          id?: string
          label: string
          sort_order?: number
        }
        Update: {
          active?: boolean
          can_refer?: boolean
          created_at?: string
          id?: string
          label?: string
          sort_order?: number
        }
        Relationships: []
      }
      profiles: {
        Row: {
          active: boolean
          branch_id: string | null
          created_at: string
          display_name: string
          id: string
          is_substitute: boolean
          professional_id: string | null
          role: string
        }
        ComputedFields: never
        Insert: {
          active?: boolean
          branch_id?: string | null
          created_at?: string
          display_name: string
          id: string
          is_substitute?: boolean
          professional_id?: string | null
          role: string
        }
        Update: {
          active?: boolean
          branch_id?: string | null
          created_at?: string
          display_name?: string
          id?: string
          is_substitute?: boolean
          professional_id?: string | null
          role?: string
        }
        Relationships: [
          {
            foreignKeyName: "profiles_branch_id_fkey"
            columns: ["branch_id"]
            isOneToOne: false
            referencedRelation: "branches"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "profiles_professional_id_fkey"
            columns: ["professional_id"]
            isOneToOne: false
            referencedRelation: "professionals"
            referencedColumns: ["id"]
          },
        ]
      }
      publications: {
        Row: {
          created_at: string
          id: string
          kind: string
          message: string
          professional_id: string
          week_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          kind: string
          message: string
          professional_id: string
          week_id: string
        }
        Update: {
          created_at?: string
          id?: string
          kind?: string
          message?: string
          professional_id?: string
          week_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "publications_professional_id_fkey"
            columns: ["professional_id"]
            isOneToOne: false
            referencedRelation: "professionals"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "publications_week_id_fkey"
            columns: ["week_id"]
            isOneToOne: false
            referencedRelation: "weeks"
            referencedColumns: ["id"]
          },
        ]
      }
      request_availability: {
        Row: {
          date: string
          request_id: string
          start_time: string
        }
        ComputedFields: never
        Insert: {
          date: string
          request_id: string
          start_time: string
        }
        Update: {
          date?: string
          request_id?: string
          start_time?: string
        }
        Relationships: [
          {
            foreignKeyName: "request_availability_request_id_fkey"
            columns: ["request_id"]
            isOneToOne: false
            referencedRelation: "request_scores"
            referencedColumns: ["request_id"]
          },
          {
            foreignKeyName: "request_availability_request_id_fkey"
            columns: ["request_id"]
            isOneToOne: false
            referencedRelation: "requests"
            referencedColumns: ["id"]
          },
        ]
      }
      requests: {
        Row: {
          available_midweek: boolean
          body_side: string | null
          body_zone: string
          branch_id: string
          coach_note: string | null
          coach_rank: number | null
          consent_at: string
          created_at: string
          description: string | null
          discard_reason: string | null
          division_id: string
          id: string
          impact: string | null
          is_duplicate: boolean
          is_follow_up: boolean
          is_late: boolean
          mechanism: string | null
          minutes_played: string | null
          onset: string | null
          pain_level: number | null
          player_id: string
          service_id: string | null
          status: string
          updated_at: string
          week_id: string
        }
        ComputedFields: never
        Insert: {
          available_midweek: boolean
          body_side?: string | null
          body_zone: string
          branch_id: string
          coach_note?: string | null
          coach_rank?: number | null
          consent_at: string
          created_at?: string
          description?: string | null
          discard_reason?: string | null
          division_id: string
          id?: string
          impact?: string | null
          is_duplicate?: boolean
          is_follow_up?: boolean
          is_late?: boolean
          mechanism?: string | null
          minutes_played?: string | null
          onset?: string | null
          pain_level?: number | null
          player_id: string
          service_id?: string | null
          status?: string
          updated_at?: string
          week_id: string
        }
        Update: {
          available_midweek?: boolean
          body_side?: string | null
          body_zone?: string
          branch_id?: string
          coach_note?: string | null
          coach_rank?: number | null
          consent_at?: string
          created_at?: string
          description?: string | null
          discard_reason?: string | null
          division_id?: string
          id?: string
          impact?: string | null
          is_duplicate?: boolean
          is_follow_up?: boolean
          is_late?: boolean
          mechanism?: string | null
          minutes_played?: string | null
          onset?: string | null
          pain_level?: number | null
          player_id?: string
          service_id?: string | null
          status?: string
          updated_at?: string
          week_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "requests_branch_id_fkey"
            columns: ["branch_id"]
            isOneToOne: false
            referencedRelation: "branches"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "requests_division_matches_branch"
            columns: ["division_id", "branch_id"]
            isOneToOne: false
            referencedRelation: "divisions"
            referencedColumns: ["id", "branch_id"]
          },
          {
            foreignKeyName: "requests_player_id_fkey"
            columns: ["player_id"]
            isOneToOne: false
            referencedRelation: "players"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "requests_service_id_fkey"
            columns: ["service_id"]
            isOneToOne: false
            referencedRelation: "services"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "requests_week_id_fkey"
            columns: ["week_id"]
            isOneToOne: false
            referencedRelation: "weeks"
            referencedColumns: ["id"]
          },
        ]
      }
      schedule_templates: {
        Row: {
          active: boolean
          created_at: string
          end_time: string
          id: string
          professional_id: string
          service_id: string
          slot_minutes: number
          start_time: string
          weekday: number
        }
        ComputedFields: never
        Insert: {
          active?: boolean
          created_at?: string
          end_time: string
          id?: string
          professional_id: string
          service_id: string
          slot_minutes?: number
          start_time: string
          weekday: number
        }
        Update: {
          active?: boolean
          created_at?: string
          end_time?: string
          id?: string
          professional_id?: string
          service_id?: string
          slot_minutes?: number
          start_time?: string
          weekday?: number
        }
        Relationships: [
          {
            foreignKeyName: "schedule_templates_professional_id_fkey"
            columns: ["professional_id"]
            isOneToOne: false
            referencedRelation: "professionals"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "schedule_templates_service_id_fkey"
            columns: ["service_id"]
            isOneToOne: false
            referencedRelation: "services"
            referencedColumns: ["id"]
          },
        ]
      }
      services: {
        Row: {
          code: string
          created_at: string
          id: string
          name: string
        }
        ComputedFields: never
        Insert: {
          code: string
          created_at?: string
          id?: string
          name: string
        }
        Update: {
          code?: string
          created_at?: string
          id?: string
          name?: string
        }
        Relationships: []
      }
      shifts: {
        Row: {
          cancellation_reason: string | null
          cancelled_at: string | null
          created_at: string
          date: string
          end_time: string
          id: string
          professional_id: string
          service_id: string
          slot_minutes: number
          start_time: string
          template_id: string | null
          week_id: string
        }
        ComputedFields: never
        Insert: {
          cancellation_reason?: string | null
          cancelled_at?: string | null
          created_at?: string
          date: string
          end_time: string
          id?: string
          professional_id: string
          service_id: string
          slot_minutes: number
          start_time: string
          template_id?: string | null
          week_id: string
        }
        Update: {
          cancellation_reason?: string | null
          cancelled_at?: string | null
          created_at?: string
          date?: string
          end_time?: string
          id?: string
          professional_id?: string
          service_id?: string
          slot_minutes?: number
          start_time?: string
          template_id?: string | null
          week_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "shifts_professional_id_fkey"
            columns: ["professional_id"]
            isOneToOne: false
            referencedRelation: "professionals"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "shifts_service_id_fkey"
            columns: ["service_id"]
            isOneToOne: false
            referencedRelation: "services"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "shifts_template_id_fkey"
            columns: ["template_id"]
            isOneToOne: false
            referencedRelation: "schedule_templates"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "shifts_week_id_fkey"
            columns: ["week_id"]
            isOneToOne: false
            referencedRelation: "weeks"
            referencedColumns: ["id"]
          },
        ]
      }
      staff_invitations: {
        Row: {
          branch_id: string | null
          created_at: string
          display_name: string
          email: string
          is_substitute: boolean
          professional_id: string | null
          role: string
        }
        ComputedFields: never
        Insert: {
          branch_id?: string | null
          created_at?: string
          display_name: string
          email: string
          is_substitute?: boolean
          professional_id?: string | null
          role: string
        }
        Update: {
          branch_id?: string | null
          created_at?: string
          display_name?: string
          email?: string
          is_substitute?: boolean
          professional_id?: string | null
          role?: string
        }
        Relationships: [
          {
            foreignKeyName: "staff_invitations_branch_id_fkey"
            columns: ["branch_id"]
            isOneToOne: false
            referencedRelation: "branches"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "staff_invitations_professional_id_fkey"
            columns: ["professional_id"]
            isOneToOne: false
            referencedRelation: "professionals"
            referencedColumns: ["id"]
          },
        ]
      }
      weeks: {
        Row: {
          created_at: string
          form_closes_at: string
          id: string
          opens_at: string
          published_at: string | null
          share_token: string
          start_date: string
          status: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          form_closes_at: string
          id?: string
          opens_at: string
          published_at?: string | null
          share_token?: string
          start_date: string
          status?: string
        }
        Update: {
          created_at?: string
          form_closes_at?: string
          id?: string
          opens_at?: string
          published_at?: string | null
          share_token?: string
          start_date?: string
          status?: string
        }
        Relationships: []
      }
    }
    Views: {
      request_scores: {
        Row: {
          request_id: string | null
          score: number | null
        }
        ComputedFields: never
        Insert: {
          request_id?: string | null
          score?: never
        }
        Update: {
          request_id?: string | null
          score?: never
        }
        Relationships: []
      }
    }
    Functions: {
      get_form_week: {
        Args: Record<PropertyKey, never>
        Returns: {
          is_late: boolean
          slots: string[]
          start_date: string
        }[]
      }
      get_public_schedule: {
        Args: { p_token: string }
        Returns: {
          date: string
          end_time: string
          player_name: string
          professional: string
          service: string
          start_time: string
        }[]
      }
      mark_attendance: {
        Args: { p_appointment_id: string; p_attended: boolean }
        Returns: undefined
      }
      submit_request: {
        Args: {
          p_available_midweek: boolean
          p_body_side?: string
          p_body_zone: string
          p_consent: boolean
          p_description?: string
          p_division_id: string
          p_document_id: string
          p_document_type: string
          p_first_name: string
          p_impact?: string
          p_last_name: string
          p_mechanism?: string
          p_minutes_played?: string
          p_onset?: string
          p_pain_level?: number
          p_service_code?: string
          p_slots: string[]
        }
        Returns: boolean
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  graphql_public: {
    Enums: {},
  },
  public: {
    Enums: {},
  },
} as const
