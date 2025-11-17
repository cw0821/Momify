import SwiftUI
import Foundation

public struct ContentView: View {
    @State private var trackName: String = "No track"
    @State private var artistName: String = "No artist"
    @State private var albumName: String = "No album"
    @State private var albumArt: Image? = nil
    @State private var albumArtURL: String? = nil
    @State private var lastTrackInfo: String = ""

    public init() {
        setDefaultDockIcon()
    }

    public var body: some View {
        VStack {
            Text("Spotify Now Playing")
                .font(.title)
                .padding()

            if let image = albumArt {
                image
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 200, height: 200)
                    .padding(.bottom)
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 200, height: 200)
                    .overlay(Text("No Album Art").foregroundColor(.gray))
                    .padding(.bottom)
            }

            VStack(alignment: .leading) {
                HStack {
                    Text("Track:").bold()
                    Text(trackName)
                }

                HStack {
                    Text("Artist:").bold()
                    Text(artistName)
                }

                HStack {
                    Text("Album:").bold()
                    Text(albumName)
                }
            }
            .padding(.leading)

            Spacer()

            VStack(spacing: 10) {
                HStack(spacing: 20) {
                    Button(action: previousTrack) {
                        Text("◀ Previous")
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }

                    Button(action: togglePlayPause) {
                        Text("Play/Pause")
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }

                    Button(action: nextTrack) {
                        Text("Next ▶")
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                }

                Button(action: fetchCurrentTrack) {
                    Text("Manual Refresh")
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding()
        .frame(minWidth: 400, minHeight: 350)
        .onAppear(perform: fetchCurrentTrack)
        .onReceive(Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()) { _ in
            self.checkTrackChange()
        }
    }
    
    private func updateTrackInfo(_ info: String) {
        self.lastTrackInfo = info
        let parts = info.components(separatedBy: "||")
        if parts.count == 4 {
            self.trackName = parts[0]
            self.artistName = parts[1]
            self.albumName = parts[2]
            self.albumArtURL = parts[3] != "" ? parts[3] : nil
        } else {
            self.trackName = parts.joined(separator: " ")
            self.artistName = ""
            self.albumName = ""
            self.albumArtURL = nil
        }

        self.albumArt = nil // clear before loading new
        setDefaultDockIcon()

        if let urlString = self.albumArtURL, let url = URL(string: urlString) {
            self.loadAlbumArt(from: url)
        }
    }

    func fetchCurrentTrack() {
        DispatchQueue.global(qos: .background).async {
            if let trackInfo = self.getSpotifyTrack() {
                DispatchQueue.main.async {
                    self.updateTrackInfo(trackInfo)
                }
            }
        }
    }

    private func checkTrackChange() {
        DispatchQueue.global(qos: .background).async {
            if let trackInfo = self.getSpotifyTrack(), trackInfo != self.lastTrackInfo {
                DispatchQueue.main.async {
                    self.updateTrackInfo(trackInfo)
                }
            }
        }
    }
    
    func getSpotifyTrack() -> String? {
        let appleScript =
        """
        tell application "Spotify"
            if it is running then
                try
                    set trackName to name of current track
                    set artistName to artist of current track
                    set albumName to album of current track
                    set artUrl to artwork url of current track
                    return trackName & "||" & artistName & "||" & albumName & "||" & artUrl
                on error
                    return "NoTrack||NoArtist||NoAlbum||"
                end try
            else
                return "NotRunning||-||-||"
            end if
        end tell
        """

        return runOsaScript(script: appleScript)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func loadAlbumArt(from url: URL) {
        URLSession.shared.dataTask(with: url) { data, _, _ in
            if let data = data {
                if let nsImage = NSImage(data: data) {
                    DispatchQueue.main.async {
                        self.albumArt = Image(nsImage: nsImage)
                        // Set the Dock icon to the album art
                        NSApplication.shared.applicationIconImage = nsImage
                    }
                }
            }
        }.resume()
    }

    private func setDefaultDockIcon() {
        let iconSize = NSSize(width: 512, height: 512)
        let image = NSImage(size: iconSize)
        image.lockFocus()
        defer { image.unlockFocus() }

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: 100),
            .foregroundColor: NSColor.white
        ]

        let text = "Momify"
        let attributedText = NSAttributedString(string: text, attributes: attributes)
        let textSize = attributedText.size()
        let rect = NSRect(
            x: (iconSize.width - textSize.width) / 2,
            y: (iconSize.height - textSize.height) / 2,
            width: textSize.width,
            height: textSize.height
        )

        NSColor.blue.setFill() // background color
        NSRect(x: 0, y: 0, width: iconSize.width, height: iconSize.height).fill()

        attributedText.draw(in: rect)

        NSApplication.shared.applicationIconImage = image
    }
    
    private func previousTrack() {
        let script = "tell application \"Spotify\" to previous track"
        _ = runOsaScript(script: script)
    }

    private func togglePlayPause() {
        let script = "tell application \"Spotify\" to playpause"
        _ = runOsaScript(script: script)
    }

    private func nextTrack() {
        let script = "tell application \"Spotify\" to next track"
        _ = runOsaScript(script: script)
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
