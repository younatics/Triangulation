//
//  TriangleView.swift
//  DelaunayTriangulationSwift
//
//  Created by Alex Littlejohn on 2016/01/08.
//  Copyright © 2016 zero. All rights reserved.
//

import UIKit
import GameplayKit

public class TriangulationView: UIView {
    public override init(frame: CGRect) {
        super.init(frame: frame)
    }
    
    convenience public init(frame: CGRect, image: UIImage, cellSize: CGFloat = 30) {
        self.init(frame: frame)
        
        let sampler = ImageSampler(image: image, size: bounds.size)
        let vertices = generateVertices(bounds.size, cellSize: cellSize)
        let triangles = Delaunay().triangulate(vertices)
        
        for triangle in triangles {
            let triangleLayer = CAShapeLayer()
            let path = triangle.toPath()
            triangleLayer.path = path
            let box = path.boundingBox
            triangleLayer.fillColor = sampler.color(at: CGPoint(x: box.midX, y: box.midY)).cgColor
            triangleLayer.backgroundColor = UIColor.clear.cgColor
            layer.addSublayer(triangleLayer)
        }
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }
    
    /// Generate set of vertices for our triangulation to use
    func generateVertices(_ size: CGSize, cellSize: CGFloat, variance: CGFloat = 0.75, seed: UInt64 = numericCast(arc4random())) -> [Vertex] {
        let cellsX = (size.width + 4 * cellSize) / cellSize
        let cellsY = (size.height + 4 * cellSize) / cellSize
        
        let bleedX = ((cellsX * cellSize) - size.width)/2
        let bleedY = ((cellsY * cellSize) - size.height)/2
        
        let _variance = cellSize * variance / 4
        
        var points = [Vertex]()
        let minX = -bleedX
        let maxX = size.width + bleedX
        let minY = -bleedY
        let maxY = size.height + bleedY
        
        let generator = GKLinearCongruentialRandomSource(seed: seed)
        for i in stride(from: minX, to: maxX, by: cellSize) {
            for j in stride(from: minY, to: maxY, by: cellSize) {
                let x = i + CGFloat.random(cellSize / 2, cellSize * 2)/2 + CGFloat(generator.nextUniform()) + CGFloat.random(-_variance, _variance)
                let y = j + CGFloat.random(cellSize / 2, cellSize * 2)/2 + CGFloat(generator.nextUniform()) + CGFloat.random(-_variance, _variance)

                points.append(Vertex(x: Double(x), y: Double(y)))
            }
        }
        return points
    }
}


/// The image drawn once at the view's size, so every triangle reads one pixel instead of cropping the image.
struct ImageSampler {
    private let width: Int
    private let height: Int
    private var pixels: [UInt8]

    init(image: UIImage, size: CGSize) {
        let width = max(Int(size.width), 1)
        let height = max(Int(size.height), 1)
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        pixels.withUnsafeMutableBytes { buffer in
            guard let cgImage = image.cgImage, let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    /// The colour at `point` in view coordinates; points outside the view read the nearest edge pixel.
    func color(at point: CGPoint) -> UIColor {
        let x = min(max(Int(point.x), 0), width - 1)
        let y = min(max(Int(point.y), 0), height - 1)
        let i = (y * width + x) * 4
        let alpha = CGFloat(pixels[i + 3]) / 255
        guard alpha > 0 else { return .clear }
        return UIColor(red: CGFloat(pixels[i]) / 255 / alpha, green: CGFloat(pixels[i + 1]) / 255 / alpha, blue: CGFloat(pixels[i + 2]) / 255 / alpha, alpha: alpha)
    }
}
