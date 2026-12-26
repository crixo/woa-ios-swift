I need files to drive my ai coding assistant. Please generate the necessary GitHub Copilot files for my project.
Use the more appropriate file types (eg. instructions, skills, ...) according to project requirements and best practices.
Devide the following project requirements into multiple files if necessary choosing the github copilot file types that best fit the requirements. Ensure that each file is well-structured and follows GitHub Copilot conventions.
Take in to consideration the project is based on 2 repos and they will be both open in vs code via a multi-root workspace. Use the repo name for any path-specific references (eg. `applyTo: "repo-A/**/*"`). the repo name you are generating files for is `woa-ios-swift`.
The project is an ios application written in Swift using SwiftUI using a nodejs backend that esposes REST APIs. 

The repo structure at root level is as follows:
```
- woa-ios-swift/
  - .github/: contains ai coding assistant files
  - README.md: overall documentation and refeence to documentation's details
  - scripts/: sh scripts for build, release on github, deploy on iphone, test execution...
  - src/: the source code according to xcode requirements
  - tests/
  - backend-reference/: open api definition and other backend references
  - docs/: feature-specific documentations
```

The project requirements are:
- Ensure code in src is fully compatible with xcode: make sure any code changes maintains the xcode files.
- Keep the implementation as simple as possible avoiding any overegeneer. The solution should be easy to maintain by a developer who is new to Swift.
- Implement DRY pattern to avoid any code duplications
- Prefer minimal, focused changes over unnecessary refactoring.
- The implementation should evolve consistelty maintaining always the same coding style across all implementations.
- Error handling should be implemented in a way that never silently ignore errors or use force-unwrapping without justification.

- Use a logging system that track any key operations aimed to troubleshoot the app
- Make sure secrets are never stored in git. If secrets are need, store it in local files excluded via .gitignored

- Dependencies should be managed using Swift Package Manager (SPM) and should be kept to a minimum. Avoid adding unnecessary dependencies that could complicate the project.
- Respect the project's minimum iOS deployment target.

- Root of source code folder must contain folders reflecting application features, functional and non-functional, not designing patterns such as Model, Views, ViewModel. That techinal folder naming could be used, if needed, within each feature folders but never at root level.
- Create 1 file per each class or code objects that have no private scope.
- Use a Disegning System approach to separate the view implementation from its appeareance. The Designing System should be implemented in a way that containes all settings for appreance such as colors, fonts, sizes, paddings, margins, layout, etc. The Designing System should be implemented in a way that allows easily to change the appreance of the entire application without touching any view implementation code.

- For each feature create or update documentations unless explicitly excluded by the prompt. Keep the documentation essential coving any key features but reducing the verbosite. One of the goal of the documentation is to simplify the maintainance with example for retitive task.
- For each feature create or update tests unless explicitly excluded by the prompt. Keep the test essential covering the happy path unless explicilty request to be more accurate.
- Make sure scipts are always updated during implementation evolution

- Keep chat outputs minimal and focused on the task at hand. Avoid unnecessary verbosity or repetition in the chat outputs. The goal is to provide clear and concise guidance to the developer without overwhelming them with information.
- Use a repeatible and consistent workflow for implementing or updating features: understand the requirements, analyze the existing code, implement the changes, update documentation and tests, and finally update scripts if needed. This workflow should be followed for every feature implementation or update.



In addition to the explicit requiremts, add also some directive for ios swift best paractise that will be enforced during the entire development. Since I'm not an experienced Swift developer I let you figure out these guidelines that they have to stich with the simplicitly principles I describe above within requirements such as simplicitly and dev juniority.