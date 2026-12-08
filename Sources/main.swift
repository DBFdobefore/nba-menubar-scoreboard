import Foundation

if CommandLine.arguments.contains("--dump") || CommandLine.arguments.contains("--links") || CommandLine.arguments.contains("--title") || CommandLine.arguments.contains("--menubar-image") || CommandLine.arguments.contains("--standings") {
    exit(DumpCommand.run())
} else {
    NBAMenuBarApp.main()
}
