import Foundation

/// Safe recursive-descent arithmetic parser supporting +, -, *, /, parentheses, and decimals.
/// Avoids Objective-C NSExpression runtime exceptions on malformed user input.
struct ArithmeticParser: Sendable {
    enum ParseError: Error, LocalizedError, Sendable {
        case empty
        case unexpectedCharacter(Character)
        case unexpectedEnd
        case missingClosingParenthesis
        case divisionByZero

        var errorDescription: String? {
            switch self {
            case .empty: "Empty expression"
            case .unexpectedCharacter(let ch): "Unexpected character '\(ch)'"
            case .unexpectedEnd: "Unexpected end of expression"
            case .missingClosingParenthesis: "Missing closing parenthesis"
            case .divisionByZero: "Division by zero"
            }
        }
    }

    static func evaluate(_ input: String) throws -> Double {
        var parser = Inner(chars: Array(input))
        parser.skipWhitespace()
        if parser.isAtEnd { throw ParseError.empty }
        let value = try parser.parseExpression()
        parser.skipWhitespace()
        if !parser.isAtEnd {
            throw ParseError.unexpectedCharacter(parser.current)
        }
        return value
    }

    private struct Inner {
        let chars: [Character]
        var index: Int = 0

        var isAtEnd: Bool { index >= chars.count }
        var current: Character { chars[index] }

        mutating func skipWhitespace() {
            while !isAtEnd && chars[index].isWhitespace {
                index += 1
            }
        }

        mutating func parseExpression() throws -> Double {
            var left = try parseTerm()
            while true {
                skipWhitespace()
                guard !isAtEnd else { break }
                let op = current
                if op == "+" || op == "-" {
                    index += 1
                    let right = try parseTerm()
                    left = op == "+" ? (left + right) : (left - right)
                } else {
                    break
                }
            }
            return left
        }

        mutating func parseTerm() throws -> Double {
            var left = try parseUnary()
            while true {
                skipWhitespace()
                guard !isAtEnd else { break }
                let op = current
                if op == "*" || op == "/" {
                    index += 1
                    let right = try parseUnary()
                    if op == "/" {
                        if right == 0 { throw ParseError.divisionByZero }
                        left /= right
                    } else {
                        left *= right
                    }
                } else {
                    break
                }
            }
            return left
        }

        mutating func parseUnary() throws -> Double {
            skipWhitespace()
            guard !isAtEnd else { throw ParseError.unexpectedEnd }
            if current == "+" {
                index += 1
                return try parseUnary()
            }
            if current == "-" {
                index += 1
                return -(try parseUnary())
            }
            return try parsePrimary()
        }

        mutating func parsePrimary() throws -> Double {
            skipWhitespace()
            guard !isAtEnd else { throw ParseError.unexpectedEnd }
            if current == "(" {
                index += 1
                let value = try parseExpression()
                skipWhitespace()
                guard !isAtEnd && current == ")" else {
                    throw ParseError.missingClosingParenthesis
                }
                index += 1
                return value
            }
            return try parseNumber()
        }

        mutating func parseNumber() throws -> Double {
            skipWhitespace()
            let start = index
            var hasDot = false
            while !isAtEnd {
                let c = current
                if c.isNumber {
                    index += 1
                } else if c == "." && !hasDot {
                    hasDot = true
                    index += 1
                } else {
                    break
                }
            }
            guard index > start else {
                throw ParseError.unexpectedCharacter(current)
            }
            let token = String(chars[start..<index])
            guard let number = Double(token) else {
                throw ParseError.unexpectedCharacter(chars[start])
            }
            return number
        }
    }
}
