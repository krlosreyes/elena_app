#!/usr/bin/env ruby
# frozen_string_literal: true

# SPEC-326 — Crea el target de la extensión WidgetKit (ElenaWidget), su
# paquete de pruebas (ElenaWidgetTests) y los vínculos con Runner, sin
# abrir Xcode. Es reproducible y revisable: el resultado queda en
# ios/Runner.xcodeproj/project.pbxproj.
#
# Uso (desde la raíz del repo; necesita la gema `xcodeproj`, que ya viene
# con CocoaPods):
#   ruby scripts/add_widget_extension.rb
#
# Es idempotente: si el target ya existe, no hace nada.
#
# Qué hace:
#   1. Target ElenaWidget (app extension, SwiftUI, iOS 16.0) con el
#      identificador <bundle de la app>.ElenaWidget. Runner se queda en iOS 15.
#   2. Archivos: ElenaWidget/*.swift, Info.plist, entitlements (App Group) y
#      PrivacyInfo.xcprivacy propios. `Shared/WidgetStorage.swift` va en
#      Runner y en la extensión.
#   3. Runner: dependencia + fase "Embed Foundation Extensions" (antes de
#      "Thin Binary", para no crear un ciclo de compilación) y el archivo
#      HomeWidgetChannel.swift.
#   4. Target de pruebas ElenaWidgetTests (sin app anfitriona: compila la
#      lógica del widget) y su esquema compartido.
#
# Lo que NO hace (pasos manuales de Carlos, ver docs/RELEASE_CHECKLIST.md):
#   - Registrar el App Group `group.com.metamorfosis.elena` y el identificador
#     <bundle>.ElenaWidget en developer.apple.com (o abrir Xcode > Signing &
#     Capabilities en Runner y ElenaWidget con su equipo).

require 'xcodeproj'

ROOT = File.expand_path('..', __dir__)
PROJECT_PATH = File.join(ROOT, 'ios', 'Runner.xcodeproj')
APP_TARGET = 'ElenaApp'
EXT_TARGET = 'ElenaWidget'
TEST_TARGET = 'ElenaWidgetTests'
EXT_DEPLOYMENT = '16.0'

project = Xcodeproj::Project.open(PROJECT_PATH)

if project.targets.any? { |t| t.name == EXT_TARGET }
  puts "El target #{EXT_TARGET} ya existe: no se hace nada."
  exit 0
end

app = project.targets.find { |t| t.name == APP_TARGET } or abort "No encuentro el target #{APP_TARGET}"

# El identificador de la extensión cuelga del de la app (lo exige Apple).
app_bundle = app.build_configurations.first.build_settings['PRODUCT_BUNDLE_IDENTIFIER']
abort 'No pude leer el bundle id de la app' if app_bundle.nil? || app_bundle.empty?
ext_bundle = "#{app_bundle}.#{EXT_TARGET}"

# ── Archivos de referencia ────────────────────────────────────────────────
flutter_group = project.main_group['Flutter']
xcconfig_ref = flutter_group.new_file('Flutter/ElenaWidget.xcconfig') # el grupo Flutter no tiene ruta propia

runner_group = project.main_group['Runner']
channel_ref = runner_group.new_file('HomeWidgetChannel.swift')

shared_group = project.main_group.new_group('Shared', 'Shared')
storage_ref = shared_group.new_file('WidgetStorage.swift')

ext_group = project.main_group.new_group(EXT_TARGET, EXT_TARGET)
swift_refs = %w[ElenaWidget.swift WidgetViews.swift WidgetSnapshot.swift WidgetDisplayLogic.swift]
             .map { |f| ext_group.new_file(f) }
ext_group.new_file('Info.plist')
ext_group.new_file('ElenaWidget.entitlements')
privacy_ref = ext_group.new_file('PrivacyInfo.xcprivacy')

test_group = project.main_group.new_group(TEST_TARGET, TEST_TARGET)
test_ref = test_group.new_file('WidgetLogicTests.swift')
fixture_ref = test_group.new_file('Fixtures/widget_cases.json')

# ── Target de la extensión ────────────────────────────────────────────────
ext = project.new_target(:app_extension, EXT_TARGET, :ios, EXT_DEPLOYMENT)
ext.add_file_references(swift_refs + [storage_ref])
ext.resources_build_phase.add_file_reference(privacy_ref)

ext.build_configurations.each do |config|
  config.base_configuration_reference = xcconfig_ref
  s = config.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = ext_bundle
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = "#{EXT_TARGET}/Info.plist"
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['CODE_SIGN_ENTITLEMENTS'] = "#{EXT_TARGET}/#{EXT_TARGET}.entitlements"
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = EXT_DEPLOYMENT
  s['SWIFT_VERSION'] = '5.0'
  s['TARGETED_DEVICE_FAMILY'] = '1'
  s['SKIP_INSTALL'] = 'YES'
  s['SUPPORTED_PLATFORMS'] = 'iphoneos iphonesimulator'
  s['SDKROOT'] = 'iphoneos'
  s['CURRENT_PROJECT_VERSION'] = '$(FLUTTER_BUILD_NUMBER)'
  s['MARKETING_VERSION'] = '$(FLUTTER_BUILD_NAME)'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  s['SWIFT_EMIT_LOC_STRINGS'] = 'YES'
end

# ── Runner: archivo del canal, dependencia y "Embed Foundation Extensions" ─
app.add_file_references([channel_ref, storage_ref])
app.add_dependency(ext)

embed = app.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
embed_file = embed.add_file_reference(ext.product_reference, true)
embed_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

# Antes de "Thin Binary": si queda después, Xcode detecta un ciclo de dependencias.
thin = app.build_phases.find { |p| p.display_name == 'Thin Binary' }
if thin
  app.build_phases.delete(embed)
  app.build_phases.insert(app.build_phases.index(thin), embed)
end

# ── Pruebas de la lógica del widget (sin app anfitriona) ──────────────────
tests = project.new_target(:unit_test_bundle, TEST_TARGET, :ios, EXT_DEPLOYMENT)
tests.add_file_references([test_ref, swift_refs[2], swift_refs[3]]) # WidgetSnapshot + WidgetDisplayLogic
tests.resources_build_phase.add_file_reference(fixture_ref)
tests.build_configurations.each do |config|
  s = config.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = "#{ext_bundle}Tests"
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['GENERATE_INFOPLIST_FILE'] = 'YES'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = EXT_DEPLOYMENT
  s['SWIFT_VERSION'] = '5.0'
  s['TARGETED_DEVICE_FAMILY'] = '1'
  s['SUPPORTED_PLATFORMS'] = 'iphoneos iphonesimulator'
  s['SDKROOT'] = 'iphoneos'
  s['CODE_SIGN_STYLE'] = 'Automatic'
end

project.save

# Esquema compartido para correr las pruebas: no depende de Pods ni de Flutter.
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(tests)
scheme.add_test_target(tests)
scheme.save_as(PROJECT_PATH, TEST_TARGET, true)

puts "Listo: #{EXT_TARGET} (#{ext_bundle}) embebida en #{APP_TARGET}; pruebas en el esquema #{TEST_TARGET}."
