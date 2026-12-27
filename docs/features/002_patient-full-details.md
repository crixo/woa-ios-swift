# Feature description
Patient details view must contain 4 sections: a header to identify the patient, all patient properties, list of `anamnesi remote` and list of `consulti`

# Constraints
- While the header section is always visible, the other 3 sections are collapsable.
- Each sreen view contains a button to navigate back to the previous view

# Acceptance criteria
- When the 3 collapsable sections are hidden, only the section title is visible
- The header contains (`ID`), `cognome`, `nome`, `data_nascita`.
- The second section contains all patient properties
- The thirth and fourth sections contains minimal data to idetify the entry and a button to navigate entity details. Do not implement the full view for now, just create a placeholder to allow navigation