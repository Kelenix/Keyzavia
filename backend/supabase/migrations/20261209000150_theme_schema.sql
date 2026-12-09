-- Keyboard theme format v1 (ADR-005): copy of shared/theme-schema/keyboard-theme.schema.json.
-- The database validates every theme against it. A test checks that the latest migration
-- defining this function matches the shared file; change both together in a new migration.
create or replace function private.keyboard_theme_schema()
returns json
language sql
immutable
as $fn$
  select $schema${
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "https://keyzavia.app/schemas/keyboard-theme-v1.json",
  "title": "Keyzavia keyboard theme",
  "description": "Single source of truth for a keyboard theme (ADR-005). Read by the Kotlin keyboard, the Flutter app, the admin, the database and the demo generator. Readers ignore unknown properties so newer catalog themes never break older app versions.",
  "type": "object",
  "required": [
    "schemaVersion",
    "background",
    "keys",
    "text"
  ],
  "properties": {
    "schemaVersion": {
      "const": 1
    },
    "background": {
      "type": "object",
      "required": [
        "type"
      ],
      "properties": {
        "type": {
          "enum": [
            "color",
            "gradient",
            "image"
          ]
        },
        "color": {
          "$ref": "#/$defs/color"
        },
        "gradient": {
          "type": "object",
          "required": [
            "colors"
          ],
          "properties": {
            "kind": {
              "enum": [
                "linear",
                "radial"
              ],
              "default": "linear"
            },
            "colors": {
              "type": "array",
              "items": {
                "$ref": "#/$defs/color"
              },
              "minItems": 2,
              "maxItems": 4
            },
            "angle": {
              "type": "number",
              "minimum": 0,
              "maximum": 360,
              "default": 135
            }
          }
        },
        "image": {
          "type": "string",
          "pattern": "^[a-z0-9._-]+$",
          "description": "Asset file name of the theme package (e.g. background.png)."
        },
        "brightness": {
          "type": "number",
          "minimum": -1,
          "maximum": 1,
          "default": 0
        }
      }
    },
    "keys": {
      "type": "object",
      "required": [
        "shape",
        "color"
      ],
      "properties": {
        "shape": {
          "enum": [
            "rounded",
            "square",
            "pill",
            "soft",
            "circle",
            "outline",
            "underline",
            "bubble"
          ]
        },
        "radius": {
          "type": "number",
          "minimum": 0,
          "maximum": 24,
          "description": "Corner radius in dp; shape default when absent."
        },
        "color": {
          "$ref": "#/$defs/color"
        },
        "opacity": {
          "type": "number",
          "minimum": 0,
          "maximum": 1,
          "default": 1
        },
        "pressedColor": {
          "$ref": "#/$defs/color"
        },
        "border": {
          "type": "object",
          "properties": {
            "color": {
              "$ref": "#/$defs/color"
            },
            "width": {
              "type": "number",
              "minimum": 0,
              "maximum": 4,
              "default": 0
            }
          }
        },
        "shadow": {
          "type": "boolean",
          "default": false
        }
      }
    },
    "specialKeys": {
      "type": "object",
      "properties": {
        "color": {
          "$ref": "#/$defs/color"
        },
        "textColor": {
          "$ref": "#/$defs/color"
        }
      }
    },
    "text": {
      "type": "object",
      "required": [
        "color"
      ],
      "properties": {
        "color": {
          "$ref": "#/$defs/color"
        },
        "font": {
          "type": "string",
          "pattern": "^[a-z0-9-]+$",
          "default": "inter",
          "description": "Font slug: bundled `inter` or a catalog font."
        },
        "size": {
          "type": "number",
          "minimum": 0.8,
          "maximum": 1.3,
          "default": 1
        }
      }
    },
    "spacing": {
      "type": "object",
      "properties": {
        "horizontal": {
          "type": "number",
          "minimum": 0,
          "maximum": 12,
          "default": 3
        },
        "vertical": {
          "type": "number",
          "minimum": 0,
          "maximum": 16,
          "default": 5
        }
      }
    },
    "toolbar": {
      "type": "object",
      "properties": {
        "background": {
          "$ref": "#/$defs/color"
        },
        "iconColor": {
          "$ref": "#/$defs/color"
        }
      }
    },
    "suggestionBar": {
      "type": "object",
      "properties": {
        "textColor": {
          "$ref": "#/$defs/color"
        },
        "highlightColor": {
          "$ref": "#/$defs/color"
        }
      }
    },
    "effects": {
      "type": "object",
      "properties": {
        "press": {
          "enum": [
            "none",
            "pop",
            "glow",
            "ripple"
          ],
          "default": "pop"
        }
      }
    },
    "sound": {
      "type": "object",
      "properties": {
        "id": {
          "type": "string",
          "pattern": "^[a-z0-9-]+$"
        },
        "volume": {
          "type": "number",
          "minimum": 0,
          "maximum": 1
        }
      }
    },
    "haptics": {
      "type": "object",
      "properties": {
        "enabled": {
          "type": "boolean"
        },
        "intensity": {
          "type": "number",
          "minimum": 0,
          "maximum": 1
        }
      }
    }
  },
  "$defs": {
    "color": {
      "type": "string",
      "pattern": "^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$",
      "description": "#RRGGBB or #RRGGBBAA"
    }
  }
}$schema$::json;
$fn$;
