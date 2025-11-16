import SwiftUI
import Foundation

public struct ContentView: View {
    @State private var currentTrack: String = "Not playing"
    @State private var isFetching: Bool = false
    
    public init() {}
    
    public var body: some View {
        VStack {
            Text("Current Spotify Track")
                .font(.title)
                .padding()
            
            Text(currentTrack)
                .font(.headline)
                .padding()
            
            Button(action: fetchCurrentTrack) {
                Text(isFetching ? "Fetching..." : "Refresh")
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .disabled(isFetching)
        }
        .padding()
        .onAppear(perform: fetchCurrentTrack)
    }
    
    func fetchCurrentTrack() {
        isFetching = true
        DispatchQueue.global(qos: .background).async {
            let track = getSpotifyTrack()
            DispatchQueue.main.async {
                self.currentTrack = track ?? "No track playing or Spotify not open"
                self.isFetching = false
            }
        }
    }
    
    func getSpotifyTrack() -> String? {
        let appleScript =
        """
        tell application "Spotify"
            if player state is playing then
                return name of current track & " - " & name of artist of current track
            else
                return "Spotify is not playing"
            end if
        end tell
        """
        
        return runOsaScript(script: appleScript)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    func runOsaScript(script: String) -> String? {
        let process = Process()
        process.launchPath = "/usr/bin/osascript"
        process.arguments = ["-e", script]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe() // ignore
        do {
            try process.run()
            process.waitUntilExit()
            if process.terminationStatus == 0 {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                return String(data: data, encoding: .utf8)
            }
        } catch {
            print("Error running osascript: \(error)")
        }
        return nil
    }
}
