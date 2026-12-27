# Feature description
Consulto Details screen view contains a header section with all consulto's properties and 4 body's sections: a section for `anamnesi_prossima`,  and a section for each consulto's collection such as `trattamenti`, `valutazioni`, and `esami`.

# Constraints
- While the header section is always visible, the other 4 sections are collapsable.
- Each sreen view contains a button to navigate back to the previous view
- Use woa-openapi.json for data retrieval and data structure.
- Use WOAAPIBaseURL from Info.plist to get base backend url.

# Acceptance criteria
- The 4 body sections are displayed same as Patient's details using a collapse mode visual.
- The header section is fixed on top with no collapse mode.
- Each collection has an `add` button to show a dedicated screen to create a new entity.
- `Consulto` section has an `edit` button to open a dedicated screen to modify the entity
- `anamnesi_prossima` has an `add` button, if the enitity does not exit yet for that consulto, or an `edit` button to open a screen to add or modify it.