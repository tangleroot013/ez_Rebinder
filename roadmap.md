# 🦆 Duck-Rebinder (ez_Rebinder) Long-Term Roadmap & Brainstorming

Moving from our robust v2.2 YAML-driven macro engine into future versions opens up exciting possibilities for making `ez_Rebinder` the premier utility for power users and developers.

## 🚀 v2.3: The Local Web Dashboard & Visual Designer
* **Browser-Based UI:** A lightweight local web interface (powered by Python or Node.js) running on `localhost` to let users visually map buttons, test key sequences, and toggle the daemon without editing YAML by hand.
* **Macro Playground:** A visual recorder that allows users to press a button sequence on their keyboard and automatically convert it into the proper `ydotool` code syntax.
* **Live Event Streamer:** A real-time debugging feed in the browser showing raw input events and active macro triggers.

## 🌐 v3.0: Cross-Platform Expansion & Ecosystem
* **macOS Native Support:** Integration with native Quartz event taps or helper wrappers to support Apple Silicon and Intel Macs seamlessly.
* **Windows Service Integration:** A companion background service utilizing Windows low-level hook APIs to bring the exact same YAML schema and panic chord safety to Windows users.
* **Community Macro Hub:** A centralized, open-source repository where users can share pre-made YAML profiles for popular applications (e.g., code editors, design tools, and web browsers).

## 🧠 v4.0: Intelligent Context Awareness
* **Dynamic Window Matching:** Leveraging active window title detection to automatically switch YAML profiles on the fly (e.g., coding macros in your editor, browsing macros in your web browser).
* **Smart Modifiers:** Support for conditional macros (e.g., "If held for 500ms, trigger macro A; if tapped quickly, trigger macro B").

## 🛡️ Developer Experience & Quality Assurance
* **Automated BATS Testing:** Implement Bash Automated Testing System scripts to validate YAML parser logic, config validation errors, and signal traps before deployment.
* **One-Click Installers:** Pre-compiled release bundles with automated permission setup for `uinput` across major Linux distributions (Ubuntu, Fedora, Arch).
