//
//  TriangulationTests.swift
//  TriangulationTests
//
//  Deterministic tests for the Delaunay triangulation core and the vertex model.
//  These run headlessly on the simulator.
//

import XCTest
import CoreGraphics
import UIKit
@testable import Triangulation

@MainActor
final class TriangulationTests: XCTestCase {

    func testVertexEqualityAndPoint() {
        let a = Vertex(x: 1, y: 2)
        let b = Vertex(x: 1, y: 2)
        let c = Vertex(x: 3, y: 4)
        XCTAssertEqual(a, b)
        XCTAssertNotEqual(a, c)
        XCTAssertEqual(a.pointValue(), CGPoint(x: 1, y: 2))
    }

    func testEdgeIsUndirected() {
        let v1 = Vertex(x: 0, y: 0)
        let v2 = Vertex(x: 1, y: 1)
        XCTAssertEqual(Edge(vertex1: v1, vertex2: v2), Edge(vertex1: v2, vertex2: v1))
        // Undirected equality now implies equal hashes (Hashable contract).
        XCTAssertEqual(
            Edge(vertex1: v1, vertex2: v2).hashValue,
            Edge(vertex1: v2, vertex2: v1).hashValue
        )
    }

    func testTriangulateSquareProducesTriangles() {
        let square = [
            Vertex(x: 0, y: 0),
            Vertex(x: 100, y: 0),
            Vertex(x: 100, y: 100),
            Vertex(x: 0, y: 100)
        ]

        let triangles = Delaunay().triangulate(square)

        // A convex quad triangulates into at least two triangles.
        XCTAssertGreaterThanOrEqual(triangles.count, 2)
        // Every emitted triangle has three distinct vertices.
        for triangle in triangles {
            XCTAssertNotEqual(triangle.vertex1, triangle.vertex2)
            XCTAssertNotEqual(triangle.vertex2, triangle.vertex3)
            XCTAssertNotEqual(triangle.vertex1, triangle.vertex3)
        }
    }

    func testTriangulateEmptyInputReturnsNoTriangles() {
        XCTAssertTrue(Delaunay().triangulate([]).isEmpty)
    }

    func testEveryTriangleTakesItsColourFromTheImage() {
        // Left half red, right half blue, on an image larger than the view.
        let image = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 200)).image { context in
            UIColor.red.setFill(); context.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
            UIColor.blue.setFill(); context.fill(CGRect(x: 200, y: 0, width: 200, height: 200))
        }
        let view = TriangulationView(frame: CGRect(x: 0, y: 0, width: 100, height: 50), image: image, cellSize: 10)
        let fills = (view.layer.sublayers ?? []).compactMap { ($0 as? CAShapeLayer)?.fillColor }

        XCTAssertFalse(fills.isEmpty)
        // No triangle is left clear, including the ones that reach past the view's edge.
        XCTAssertTrue(fills.allSatisfy { $0.alpha == 1 })
        // Each triangle is coloured from its own place in the image, so both halves show up.
        let reds = fills.filter { ($0.components?[0] ?? 0) > 0.9 }.count
        let blues = fills.filter { ($0.components?[2] ?? 0) > 0.9 }.count
        XCTAssertGreaterThan(reds, fills.count / 4)
        XCTAssertGreaterThan(blues, fills.count / 4)

        let sampler = ImageSampler(image: image, size: CGSize(width: 100, height: 50))
        var red: CGFloat = 0, blue: CGFloat = 0
        sampler.color(at: CGPoint(x: 10, y: 25)).getRed(&red, green: nil, blue: &blue, alpha: nil)
        XCTAssertEqual(red, 1, accuracy: 0.02)
        sampler.color(at: CGPoint(x: 90, y: 25)).getRed(&red, green: nil, blue: &blue, alpha: nil)
        XCTAssertEqual(blue, 1, accuracy: 0.02)
        sampler.color(at: CGPoint(x: 500, y: -20)).getRed(&red, green: nil, blue: &blue, alpha: nil)
        XCTAssertEqual(blue, 1, accuracy: 0.02)

        // A see-through pixel keeps its full colour next to its alpha.
        let glass = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { context in
            UIColor.green.withAlphaComponent(0.5).setFill(); context.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
        }
        var green: CGFloat = 0, alpha: CGFloat = 0
        ImageSampler(image: glass, size: CGSize(width: 10, height: 10)).color(at: CGPoint(x: 5, y: 5)).getRed(nil, green: &green, blue: nil, alpha: &alpha)
        XCTAssertEqual(green, 1, accuracy: 0.03)
        XCTAssertEqual(alpha, 0.5, accuracy: 0.03)
    }
}
