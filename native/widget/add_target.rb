# يضيف هدف الويدجت لمشروع iOS اللي يتولّد كل بناء (بعد cap add وقبل التوقيع). التشغيل من جذر المستودع
require 'xcodeproj'
require 'fileutils'

NAME = 'KhafetWidgetExtension'
SRC = 'native/widget'
DST = 'ios/App/KhafetWidget'
FileUtils.rm_rf(DST)
FileUtils.mkdir_p(DST)
files = %w[KhafetWidget.swift WidgetViews.swift WidgetModel.swift KhVault.swift OpenComplaintsIntent.swift ShowDayIntent.swift]
(files + %w[Info.plist KhafetWidget.entitlements]).each { |f| FileUtils.cp("#{SRC}/#{f}", "#{DST}/#{f}") }

p = Xcodeproj::Project.open('ios/App/App.xcodeproj')
app = p.targets.find { |t| t.name == 'App' }
abort 'target exists' if p.targets.any? { |t| t.name == NAME }

w = p.new_target(:app_extension, NAME, :ios, '17.0', nil, :swift)
g = p.main_group.new_group('KhafetWidget', 'KhafetWidget')
refs = files.to_h { |f| [f, g.new_file(f)] }
w.add_file_references(refs.values)
app.add_file_references([refs['KhVault.swift'], refs['OpenComplaintsIntent.swift']])   # نية الزر تشتغل داخل التطبيق

w.build_configurations.each do |c|
  c.build_settings.merge!(
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.khafet.partners.widget', 'PRODUCT_NAME' => '$(TARGET_NAME)', 'INFOPLIST_FILE' => 'KhafetWidget/Info.plist',
    'GENERATE_INFOPLIST_FILE' => 'NO', 'CODE_SIGN_ENTITLEMENTS' => 'KhafetWidget/KhafetWidget.entitlements', 'SWIFT_VERSION' => '5.0',
    'IPHONEOS_DEPLOYMENT_TARGET' => '17.0', 'TARGETED_DEVICE_FAMILY' => '1', 'SKIP_INSTALL' => 'YES', 'APPLICATION_EXTENSION_API_ONLY' => 'YES',
    'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'], 'CLANG_ENABLE_MODULES' => 'YES'
  )
end
app.add_dependency(w)
e = app.new_copy_files_build_phase('Embed Foundation Extensions')
e.symbol_dst_subfolder_spec = :plug_ins
e.add_file_reference(w.product_reference).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
p.save
puts "added #{NAME}"
