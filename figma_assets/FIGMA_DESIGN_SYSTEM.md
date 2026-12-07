# 📐 DDev Hub Design System Specification for Figma

## 1. Frame & Device Layout
* **Target Screen**: iPhone 14 / Modern Android Ratio (`390 x 844 px`)
* **Corner Radius Device**: `44 px`
* **Status Bar Height**: `44 px`
* **Bottom Navigation Bar Height**: `68 px` (Padding bottom: `6 px`)
* **Horizontal Page Padding**: `16 px` - `20 px`
* **Card Spacing (Vertical Gap)**: `12 px` - `14 px`

---

## 2. Color Styles (Figma Variables)

### Brand Colors
* `Primary/Default`: `#4F46E5` (rgb: `79, 70, 229`)
* `Primary/Dark`: `#3730A3` (rgb: `55, 48, 163`)
* `Primary/Light`: `#EEF2FF` (rgb: `238, 242, 255`)
* `Primary/Gradient`: `linear-gradient(135deg, #4F46E5 0%, #2563EB 100%)`
* `Purple/Accent`: `linear-gradient(135deg, #7C3AED 0%, #4F46E5 100%)`

### Semantic Colors
* `Success/Default`: `#10B981` (rgb: `16, 185, 129`)
* `Success/Dark`: `#059669` (rgb: `5, 150, 105`)
* `Success/Light`: `#ECFDF5` (rgb: `236, 253, 245`)
* `Success/Gradient`: `linear-gradient(135deg, #059669 0%, #047857 100%)`

* `Warning/Default`: `#F59E0B` (rgb: `245, 158, 11`)
* `Warning/Dark`: `#D97706` (rgb: `217, 119, 6`)
* `Warning/Light`: `#FEF3C7` (rgb: `254, 243, 199`)

* `Danger/Default`: `#EF4444` (rgb: `239, 68, 68`)
* `Danger/Dark`: `#DC2626` (rgb: `220, 38, 38`)
* `Danger/Light`: `#FEF2F2` (rgb: `254, 242, 242`)

* `Teal/Default (Materi)`: `#0D9488` (rgb: `13, 148, 136`)
* `Teal/Light`: `#CCFBF1` (rgb: `204, 251, 241`)

### Neutral Grayscale (Slate)
* `Slate/900 (Headings)`: `#0F172A`
* `Slate/800 (Card Titles)`: `#1E293B`
* `Slate/700 (Body Bold)`: `#334155`
* `Slate/600 (Body Regular)`: `#475569`
* `Slate/500 (Captions/Muted)`: `#64748B`
* `Slate/400 (Icons/Placeholders)`: `#94A3B8`
* `Slate/300 (Dividers)`: `#CBD5E1`
* `Slate/200 (Borders)`: `#E2E8F0`
* `Slate/100 (Chips/Segments)`: `#F1F5F9`
* `Slate/50 (Background)`: `#F8FAFC`
* `White (Cards/Surface)`: `#FFFFFF`

---

## 3. Typography Hierarchy (Plus Jakarta Sans)

* **Display 1 (Large Stat/IPK)**: 36px - 44px | Bold 800 | Line-height: 1.1
* **Heading 1 (Screen Title)**: 20px - 22px | ExtraBold 800 | Line-height: 1.2
* **Heading 2 (Card Title / Subtitle)**: 15px - 16px | Bold 800 | Line-height: 1.3
* **Heading 3 (Component Header)**: 14px | SemiBold 700 | Line-height: 1.3
* **Body Regular**: 12px - 13px | Regular 400 & Medium 500 | Line-height: 1.45
* **Caption / Badge**: 10px - 11px | Bold 800 & SemiBold 700 | Line-height: 1.2

---

## 4. Components & Auto-Layout Rules

### Cards
* **Auto-Layout**: Direction: Vertical | Padding: `14px` - `16px` | Gap: `8px` - `10px`
* **Corner Radius**: `16px`
* **Stroke**: `1px solid #E2E8F0`
* **Fill**: `#FFFFFF`
* **Drop Shadow**: `X: 0, Y: 2, Blur: 8, Spread: 0, Color: rgba(0, 0, 0, 0.03)`

### Segmented Control
* **Auto-Layout**: Direction: Horizontal | Padding: `4px` | Gap: `4px`
* **Corner Radius Container**: `12px` - `14px` | Fill: `#F1F5F9`
* **Active Tab**: Fill `#FFFFFF`, Corner Radius `8px` - `10px`, Shadow `Y: 2, Blur: 4, rgba(0,0,0,0.05)`
* **Active Text**: Font 12px Bold 800, Color: `#4F46E5` / `#0D9488` / `#10B981`

### Badges / Tags
* **Auto-Layout**: Direction: Horizontal | Padding: `3px 8px` | Gap: `4px`
* **Corner Radius**: `6px`
* **Font**: 10px - 11px Bold 800
