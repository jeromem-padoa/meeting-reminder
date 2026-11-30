APP_NAME   := MeetingReminder
BUNDLE_ID  := local.perso.MeetingReminder
CONFIG     ?= release
BUILD_DIR  := build
APP        := $(BUILD_DIR)/$(APP_NAME).app
INSTALL_DIR ?= $(HOME)/Applications
ICON_SRC   := Resources/AppIcon.png
ICNS       := $(BUILD_DIR)/AppIcon.icns
VERSION    := $(shell /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
DMG        := $(BUILD_DIR)/$(APP_NAME)-$(VERSION).dmg
DMG_STAGING := $(BUILD_DIR)/dmg

.DEFAULT_GOAL := app
.PHONY: app dmg compile install run uninstall clean logs reset-calendar help

help: ## Affiche cette aide
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

compile: ## Compile le binaire Swift (CONFIG=release|debug)
	swift build -c $(CONFIG)

$(ICNS): $(ICON_SRC)
	@echo "▸ Génération de l'icône…"
	rm -rf "$(BUILD_DIR)/AppIcon.iconset"
	mkdir -p "$(BUILD_DIR)/AppIcon.iconset"
	@for s in 16 32 128 256 512; do \
		sips -z $$s $$s "$<" --out "$(BUILD_DIR)/AppIcon.iconset/icon_$${s}x$${s}.png" >/dev/null; \
		d=$$((s * 2)); \
		sips -z $$d $$d "$<" --out "$(BUILD_DIR)/AppIcon.iconset/icon_$${s}x$${s}@2x.png" >/dev/null; \
	done
	iconutil -c icns "$(BUILD_DIR)/AppIcon.iconset" -o "$@"
	rm -rf "$(BUILD_DIR)/AppIcon.iconset"

app: compile $(ICNS) ## Assemble et signe build/MeetingReminder.app
	@echo "▸ Assemblage du bundle…"
	rm -rf "$(APP)"
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	cp "$$(swift build -c $(CONFIG) --show-bin-path)/$(APP_NAME)" "$(APP)/Contents/MacOS/$(APP_NAME)"
	cp Resources/Info.plist "$(APP)/Contents/Info.plist"
	cp "$(ICNS)" "$(APP)/Contents/Resources/AppIcon.icns"
	@echo "▸ Signature ad hoc…"
	codesign --force --sign - --timestamp=none "$(APP)"
	@echo "✓ $(APP)"

dmg: app ## Crée build/MeetingReminder-<version>.dmg
	@echo "▸ Création du DMG $(DMG)…"
	rm -rf "$(DMG_STAGING)" "$(DMG)"
	mkdir -p "$(DMG_STAGING)"
	cp -R "$(APP)" "$(DMG_STAGING)/"
	ln -s /Applications "$(DMG_STAGING)/Applications"
	hdiutil create -volname "$(APP_NAME)" -srcfolder "$(DMG_STAGING)" -fs HFS+ -format UDZO -ov "$(DMG)"
	rm -rf "$(DMG_STAGING)"
	@echo "✓ $(DMG)"

install: app ## Installe dans /Applications et lance l'app
	-pkill -x "$(APP_NAME)"
	rm -rf "$(INSTALL_DIR)/$(APP_NAME).app"
	cp -R "$(APP)" "$(INSTALL_DIR)/"
	open "$(INSTALL_DIR)/$(APP_NAME).app"
	@echo "✓ Lancé depuis $(INSTALL_DIR)/$(APP_NAME).app"

run: app ## Lance le bundle local (sans installer)
	-pkill -x "$(APP_NAME)"
	open "$(APP)"

uninstall: ## Supprime l'app de /Applications
	-pkill -x "$(APP_NAME)"
	rm -rf "$(INSTALL_DIR)/$(APP_NAME).app"

clean: ## Supprime les artefacts de build
	rm -rf "$(BUILD_DIR)" .build

logs: ## Suit les logs de l'app
	log stream --predicate 'process == "$(APP_NAME)"'

reset-calendar: ## Réinitialise l'autorisation d'accès à l'agenda
	tccutil reset Calendar $(BUNDLE_ID)
