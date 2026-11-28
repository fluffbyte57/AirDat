//
//  WeatherRepMenu.swift
//  AirDat
//
//  Created by Yacov Daki on 11/27/26.
//
import SwiftUI

@Observable
class AppState{
    var metarText: String = ""
    var currentMETAR = decodedMETAR()
}

struct decodedMETAR{
    var station: String = "Unknown"
    var time: String = "Unknown"
    var wind: String = "Unknown"
    var visibility: String = "Unknown"
    var weather: [String] = []
    var clouds: [String] = []
    var temperature: String = "Unknown"
    var altimeter: String = "Unknown"
    var remarks: String = "Unknown"
}



struct WeatherSearchView: View{
    @State var appState = AppState()
    
    var body: some View{
        titleBar()
        searchBarUI(appState: appState)
    }
}

struct decodedResult: View {
    @State var appState = AppState()
    let metar: decodedMETAR
    
    var body: some View {

        VStack(alignment: .leading, spacing: 20){
                    HStack{
                        Image(systemName: "airplane")
                        Text("Airport: \(metar.station)")
                        Spacer()
                    }
                    HStack{
                        Image(systemName: "clock")
                        Text("Time: \(metar.time)")
                    }
                    HStack{
                        Image(systemName: "wind")
                        Text("Winds: \(metar.wind)")
                    }
                    HStack{
                        Image(systemName: "eye")
                        Text("Visibility: \(metar.visibility)")
                    }
                    HStack{
                        Image(systemName: "cloud.sun")
                        Text("Weather: \(metar.weather)")
                    }
                    HStack{
                        Image(systemName: "cloud")
                        Text("Clouds: \(metar.clouds)")
                    }
                    HStack{
                        Image(systemName: "thermometer")
                        Text("Temperature: \(metar.temperature)")
                    }
                    HStack{
                        Image(systemName: "barometer")
                        Text("Altimeter: \(metar.altimeter)")
                    }

                    HStack{
                        Image(systemName: "info.circle")
                        Text("Remarks: \(metar.remarks)")
                    }
                    
                }
                .padding(20)
                .frame(width: 350, height: 420)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                .shadow(radius: 15)
                ///.padding(10)
    }
}

struct searchBarUI: View {
    @Bindable var appState = AppState()
    @State var metar = decodedMETAR()
    @State private var searchText = ""
    @State var result = "Search an Airport"
    
    
    
    var body: some View {
        //currentMETAR = parseMETAR(appState.metarText)
        NavigationStack{
                    VStack{
                        Text(result)
                    }
                    .frame(width: 350, height: 100)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .shadow(radius: 10)
                    .padding()
            decodedResult(metar: metar)
            Spacer()
            .searchable(text: $searchText, prompt: "ICAO code (KMIA)")
            .onSubmit(of: .search){

                Task{ await search()}
                
            }
        }
    }
    func search() async {
        let code = searchText.trimmingCharacters(in: .whitespaces).uppercased()
        let text = await fetchWeather(for: code)
        result = text
        metar = parseMETAR(text)
            
        }

        func fetchWeather(for code: String) async -> String {
            let urlString = "https://aviationweather.gov/api/data/metar?ids=\(code)&format=raw"
            guard let url = URL(string: urlString) else { return "Bad URL" }
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                let text = String(decoding: data, as: UTF8.self)
                return text.isEmpty ? "No data found for \(code)" : text
            } catch {
                return "Error: \(error.localizedDescription)"
            }
        }
    }


func parseMETAR(_ rawText: String) -> decodedMETAR {
        var result = decodedMETAR()
        
        // Clean up extra spaces and make everything uppercase
        let cleaned = rawText.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if cleaned.isEmpty { return result }
        
        // Step A: Separate Remarks ("RMK") first so it doesn't confuse the main parser
        let mainAndRemarks = cleaned.components(separatedBy: " RMK ")
        let mainPart = mainAndRemarks[0]
        if mainAndRemarks.count > 1 {
            result.remarks = mainAndRemarks[1]
        }
        
        // Step B: Splice the main report into individual words (tokens)
        let tokens = mainPart.components(separatedBy: " ")
        
        // Step C: Loop through every token and check its format using Regex
        for (index, token) in tokens.enumerated() {
            
            // 1. Station ID: First 4-letter word (ignoring "METAR" or "SPECI")
            if (index == 0 || index == 1), token.wholeMatch(of: /^[A-Z]{4}$/) != nil, token != "METAR", token != "SPECI" {
                result.station = token
            }
            
            // 2. Time: 2 digits for day, 4 digits for UTC time, ending in Z (e.g., 112053Z)
            else if let match = token.wholeMatch(of: /^(\d{2})(\d{2})(\d{2})Z$/) {
                result.time = "Day \(match.1) at \(match.2):\(match.3) UTC"
            }
            
            // 3. Wind: 3 digits direction (or VRB), 2-3 digits speed, optional Gust, ending in KT
            else if let match = token.wholeMatch(of: /^(\d{3}|VRB)(\d{2,3})(?:G(\d{2,3}))?KT$/) {
                let dir = match.1 == "VRB" ? "Variable" : "\(match.1)°"
                let speed = "\(Int(match.2) ?? 0) kts"
                if let gust = match.3 {
                    result.wind = "\(dir) at \(speed), gusting \(Int(gust) ?? 0) kts"
                } else {
                    result.wind = "\(dir) at \(speed)"
                }
            }
            
            // 4. Visibility: Ends with SM (e.g., 10SM or 3SM)
            else if let match = token.wholeMatch(of: /^(\d+(?:\/\d+)?)SM$/) {
                result.visibility = "\(match.1) statute miles"
            }
            
            // 5. Sky Condition: Coverage code + 3 digits for altitude in hundreds of feet
            else if let match = token.wholeMatch(of: /^(FEW|SCT|BKN|OVC)(\d{3})$/) {
                let coverNames = ["FEW": "Few", "SCT": "Scattered", "BKN": "Broken", "OVC": "Overcast"]
                let cover = coverNames[String(match.1)] ?? String(match.1)
                let altitude = (Int(match.2) ?? 0) * 100
                result.clouds.append("\(cover) at \(altitude) ft")
            }
            
            // 6. Temp / Dew Point: Two digits (optional M for minus) separated by a slash
            else if let match = token.wholeMatch(of: /^(M?\d{2})\/(M?\d{2})$/) {
                let temp = match.1.replacingOccurrences(of: "M", with: "-")
                let dew = match.2.replacingOccurrences(of: "M", with: "-")
                result.temperature = "\(temp)°C / \(dew)°C"
            }
            
            // 7. Altimeter: Starts with A followed by 4 digits (e.g., A3004 -> 30.04)
            else if let match = token.wholeMatch(of: /^A(\d{2})(\d{2})$/) {
                result.altimeter = "\(match.1).\(match.2) inHg"
            }
            
            // 8. Basic Weather Phenomena (Rain, Snow, Mist, Fog, Thunderstorm)
            else if token.wholeMatch(of: /^(-|\+|VC)?(DZ|RA|SN|TS|BR|FG|HZ)+$/) != nil {
                result.weather.append(decodeWeatherCode(token))
            }
        }
        
        return result
    }

func decodeWeatherCode(_ code: String) -> String {
        var text = code
        text = text.replacingOccurrences(of: "-", with: "Light ")
        text = text.replacingOccurrences(of: "+", with: "Heavy ")
        text = text.replacingOccurrences(of: "VC", with: "Nearby ")
        text = text.replacingOccurrences(of: "TS", with: "Thunderstorm ")
        text = text.replacingOccurrences(of: "RA", with: "Rain ")
        text = text.replacingOccurrences(of: "SN", with: "Snow ")
        text = text.replacingOccurrences(of: "DZ", with: "Drizzle ")
        text = text.replacingOccurrences(of: "BR", with: "Mist ")
        text = text.replacingOccurrences(of: "FG", with: "Fog ")
        text = text.replacingOccurrences(of: "HZ", with: "Haze ")
        return text.trimmingCharacters(in: .whitespaces)
}

struct titleBar: View {
    var body: some View {
        Text("Airport Weather")
            .padding(.top)
            .dynamicTypeSize(.accessibility3)
            .bold()
            .multilineTextAlignment(.center)
    }
}

#Preview {
    WeatherSearchView()
}
