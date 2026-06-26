import Foundation
@testable import Rezel
import Testing

/// Verifies that Rezel's incremental parsing preserves the full tree structure
/// even for edits near the start of a large document (where `minGap` boundaries
/// may cause fragment offsets).
@Test("incremental parse near start preserves tree structure")
func incrementalParseNearStart() throws {
	let doc = String(repeating: "let x = 1;\n", count: 400)
	let parser = javaScriptParser.configure(bufferLength: 10)

	// — Full parse —
	let tree1 = parser.parse(input: doc)
	#expect(tree1.length == doc.utf16.count)

	var fullNodes = 0
	tree1.iterate(enter: { _ in fullNodes += 1; return true })
	#expect(fullNodes > 500, "full parse should give >500 nodes, got \(fullNodes)")

	// — Insert one character near position 20 (change "x =" to "xy =") —
	let pos = try doc.distance(from: doc.startIndex, to: #require(doc.range(of: "x =")?.lowerBound))
	let doc2 = String(doc[..<doc.index(doc.startIndex, offsetBy: pos)])
		+ "xy"
		+ String(doc[doc.index(doc.startIndex, offsetBy: pos + 1)...])

	// Use default minGap (128) — this is the real-world value used in the editor
	let fragments = TreeFragment.applyChanges(
		TreeFragment.addTree(tree1),
		changes: [ChangedRange(fromA: pos, toA: pos + 1, fromB: pos, toB: pos + 2)]
	)

	let tree2 = parser.parse(input: doc2, fragments: fragments)
	#expect(tree2.length == doc2.utf16.count,
	        "incremental tree length (\(tree2.length)) should match source (\(doc2.utf16.count))")

	var incNodes = 0
	tree2.iterate(enter: { _ in incNodes += 1; return true })
	#expect(incNodes > 500,
	        "incremental tree should have >500 nodes, got \(incNodes)")
}
