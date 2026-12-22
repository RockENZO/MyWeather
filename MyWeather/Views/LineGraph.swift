//
//  LineGraph.swift
//  MyWeather
//
//  Created by Rock on 9/21/2024.
//

import SwiftUI

struct LineGraph: View {
    var dataPoints: [(time: String, temp: Double)]
    
    var body: some View {
        VStack(alignment: .center) {
            // Add "Forecast" text above the LineGraph
            Text("Forecast")
                .font(.title2)
                .bold()
                .foregroundColor(.glassText)
            
            GeometryReader { geometry in
                let width = geometry.size.width
                let height = geometry.size.height
                let points = ForecastGeometry.points(dataPoints)

                if points.isEmpty {
                    Text("Hourly forecast unavailable")
                        .foregroundColor(.glassSecondaryText)
                        .frame(width: width, height: height)
                } else {

                    // Leave room for temperatures above the line and day labels below it.
                    let plot = CGRect(x: 22, y: 26, width: max(0, width - 44), height: max(0, height - 52))
                    let positions = points.map {
                        CGPoint(x: plot.minX + plot.width * $0.x, y: plot.minY + plot.height * $0.y)
                    }

                    // Every child is placed in the same coordinate space as the line.
                    ZStack {
                        Path { path in
                            path.addLines(positions)
                        }
                        .stroke(Color.blue, lineWidth: 4)

                        ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                            let position = positions[index]

                            Circle()
                                .fill(Color.orange.opacity(0.8))
                                .frame(width: 8, height: 8)
                                .position(position)

                            if index % 5 == 0 {
                                Text("\(point.temperature.formatted(.number.precision(.fractionLength(0))))°")
                                    .font(.system(size: 13))
                                    .bold()
                                    .foregroundColor(.glassText)
                                    .position(x: position.x, y: position.y - 16)
                            }

                            if !point.time.isEmpty {
                                Text(point.time)
                                    .font(.caption)
                                    .foregroundColor(.glassSecondaryText)
                                    .fixedSize()
                                    .position(x: position.x, y: height - 8)
                            }
                        }
                    }
                    .frame(width: width, height: height)
                }
            }
        }
        .frame(height: 150)
        .cornerRadius(20)
        .glassBackground(tint: .primary, opacity: 0)
    }
    

}

struct LineGraph_Previews: PreviewProvider {
    static var previews: some View {
        LineGraph(dataPoints: [
            (time: "12:00", temp: 20.0),
            (time: "13:00", temp: 22.0),
            (time: "14:00", temp: 24.0),
            (time: "15:00", temp: 23.0),
            (time: "16:00", temp: 21.0),
            (time: "17:00", temp: 19.0)
        ])
        .frame(height: 200)
        .padding()
        .background(Color.gray)
        .cornerRadius(20)
        .padding()
    }
}
