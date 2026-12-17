require 'json'
package = JSON.parse(File.read(File.join(__dir__, 'package.json')))

Pod::Spec.new do |s|
  s.name = 'KhafetWidget'
  s.version = package['version']
  s.summary = package['description']
  s.license = package['license']
  s.homepage = 'https://github.com/fadiaalzhrani-debug/khaft-partners'
  s.author = 'Khafet'
  s.source = { :git => 'https://github.com/fadiaalzhrani-debug/khaft-partners.git', :tag => s.version.to_s }
  s.source_files = 'ios/Plugin/**/*.{swift,h,m}'
  s.ios.deployment_target = '13.0'
  s.dependency 'Capacitor'
  s.frameworks = 'WidgetKit', 'Security'
  s.swift_version = '5.1'
end
