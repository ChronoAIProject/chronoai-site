require "yaml"

# Inspect the workflow that GitHub runs, then execute its local render step.
workflow = YAML.safe_load(File.read(".github/workflows/publish.yml"))
site = YAML.safe_load(File.read("_quarto.yml"))
build = workflow.fetch("jobs").fetch("build")
deploy = workflow.fetch("jobs").fetch("deploy")
steps = build.fetch("steps")
render = steps.index { |step| step["run"] == "quarto render" }
upload = steps.index { |step| step["uses"] == "actions/upload-pages-artifact@v3" }
output = site.fetch("project").fetch("output-dir")

unless render && upload && render < upload && !steps[render].key?("if") &&
       steps[upload].fetch("with").fetch("path") == output &&
       deploy.fetch("needs") == "build" &&
       deploy.fetch("steps").any? { |step| step["uses"] == "actions/deploy-pages@v4" }
  abort "Pages requires a render before uploading the Quarto output and a deploy that depends on the build"
end

success = system(*steps[render].fetch("run").split)
exit($?&.exitstatus || 1) unless success

pages = Dir.glob("*.qmd").reject { |path| path.start_with?("_") }
abort "Quarto produced no pages" if pages.empty?
pages.each do |path|
  html = File.join(output, path.sub(/\.qmd\z/, ".html"))
  abort "Missing rendered page #{html}" unless File.file?(html) && File.size?(html)
end
