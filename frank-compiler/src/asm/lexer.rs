use core::fmt;

use chumsky::{prelude::*, text::Char};

use crate::asm::{Span, Spanned};

#[derive(Clone, Debug, PartialEq)]
pub(super) enum InstrType {
    R,
    I,
    N,
    S,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) enum Token<'src> {
    Op(&'src str),
    Ctrl(&'src str),
    Num(i64),
    Ident(&'src str),
    Str(&'src str),
    Instr(InstrType, &'src str),
    Inline,
    Macro,
    Fn,
    Const,
    Let,
    Set,
    If,
    Else,
    Store,
    Image,
    While,
    Loop,
}

impl fmt::Display for Token<'_> {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            Token::Op(x) => write!(f, "{x}"),
            Token::Ctrl(x) => write!(f, "{x}"),
            Token::Num(x) => write!(f, "{x}"),
            Token::Str(x) => write!(f, "{x}"),
            Token::Ident(x) => write!(f, "{x}"),
            Token::Instr(_, x) => write!(f, "{x}"),
            Token::Inline => write!(f, "inline"),
            Token::Macro => write!(f, "macro"),
            Token::Fn => write!(f, "fn"),
            Token::Const => write!(f, "const"),
            Token::Let => write!(f, "let"),
            Token::Set => write!(f, "set"),
            Token::If => write!(f, "if"),
            Token::Else => write!(f, "else"),
            Token::Store => write!(f, "store"),
            Token::While => write!(f, "while"),
            Token::Loop => write!(f, "loop"),
            Token::Image => write!(f, "image"),
        }
    }
}

fn num_lexer<'src>() -> impl Parser<'src, &'src str, Token<'src>, extra::Err<Rich<'src, char, Span>>>
{
    let int = |radix| {
        any()
            .filter(move |c: &char| c.is_digit(radix))
            .repeated()
            .at_least(1)
            .to_slice()
    };

    let hex_num = just("0x")
        .ignore_then(int(16))
        .map(|s| Token::Num(i64::from_str_radix(s, 16).unwrap()));

    let bin_num = just("0b")
        .ignore_then(int(2))
        .map(|s| Token::Num(i64::from_str_radix(s, 2).unwrap()));

    let oct_num = just("0o")
        .ignore_then(int(8))
        .map(|s| Token::Num(i64::from_str_radix(s, 8).unwrap()));

    let plain_num = int(10).from_str().unwrapped().map(Token::Num);

    choice((hex_num, bin_num, oct_num, plain_num)).boxed()
}

pub(super) fn lexer<'src>()
-> impl Parser<'src, &'src str, Vec<Spanned<Token<'src>>>, extra::Err<Rich<'src, char, Span>>> {
    let num = num_lexer();

    let op = one_of("+*-/!=<>^&|%")
        .repeated()
        .at_least(1)
        .to_slice()
        .map(Token::Op);

    let ident = text::ascii::ident().map(|ident: &str| match ident {
        "add" | "addu" | "addcu" | "sub" | "cmp" | "and" | "or" | "xor" | "not" | "lsh" | "ash"
        | "load" | "stor" => Token::Instr(InstrType::R, ident),
        "addi" | "addui" | "addci" | "addcui" | "subi" | "cmpi" | "lshi" | "ashi" => {
            Token::Instr(InstrType::I, ident)
        }
        "adc" | "timr" | "be" | "bne" | "blow" | "bnlow" | "bflow" | "bnflow" | "bcar"
        | "bncar" | "bneg" | "bnneg" | "bz" | "bnz" | "jmpa" | "flgs" | "bgt" | "bgte" | "blt"
        | "blte" | "ba" | "bae" | "bb" | "bbe" => Token::Instr(InstrType::S, ident),
        "nop" | "halt" => Token::Instr(InstrType::N, ident),
        "if" => Token::If,
        "else" => Token::Else,
        "macro" => Token::Macro,
        "inline" => Token::Inline,
        "fn" => Token::Fn,
        "const" => Token::Const,
        "let" => Token::Let,
        "set" => Token::Set,
        "store" => Token::Store,
        "image" => Token::Image,
        "while" => Token::While,
        "loop" => Token::Loop,
        _ => Token::Ident(ident),
    });

    let ctrl = choice(["(", ")", "[", "]", "{", "}", ";", ",", "$", "->", "@", "#"].map(just))
        .map(Token::Ctrl)
        .boxed();

    let string_literal = just('"')
        .ignore_then(none_of('"').repeated().to_slice())
        .then_ignore(just('"'))
        .map(Token::Str);

    let token = choice((num, ctrl, op, ident, string_literal)).boxed();

    let singleline_comment = just("//")
        .then(any().and_is(just("\n").not()).repeated())
        .padded();

    let multiline_comment = just("/*")
        .then(any().and_is(just("*/").not()).repeated())
        // We have to then_ignore here because single line_comment keeps track of two values
        .then_ignore(just("*/"))
        .padded();

    let comment = choice((singleline_comment, multiline_comment))
        .padded()
        .repeated();

    token
        .map_with(|tok, e| (tok, e.span()))
        .padded_by(comment)
        .padded()
        .recover_with(skip_then_retry_until(any().ignored(), end()))
        .repeated()
        .collect()
        .boxed()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_num_hex() {
        let num_parser = num_lexer();

        let input = "0x0B0A";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0xB0A));

        let input = "0x1F0A";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0x1F0A));

        let input = "0x1f0a";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0x1F0A));

        let input = "0x0000";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0x0));

        let input = "0X1";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0x1Zf";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);
    }

    #[test]
    fn test_num_bin() {
        let num_parser = num_lexer();

        let input = "0b0101";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0b101));

        let input = "0b1111";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0b1111));

        let input = "0b0000";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0b0));

        let input = "0B1";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0b2";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0b12";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);
    }

    #[test]
    fn test_num_oct() {
        let num_parser = num_lexer();

        let input = "0o0707";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0o707));

        let input = "0o1600";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0o1600));

        let input = "0o0000";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0o0));

        let input = "0O1";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0o9";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);
    }

    #[test]
    fn test_num_dec() {
        let num_parser = num_lexer();

        let input = "";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "A";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0990";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(990));

        let input = "1";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(1));
    }

    #[test]
    fn lex_immediate() {
        let lex = lexer();

        let input = r#"
            addi 10 5
        "#;

        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Instr(InstrType::I, "addi"),
            Token::Num(10),
            Token::Num(5),
        ];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_register() {
        let lex = lexer();

        let input = r#"
            add $10 5
        "#;

        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Instr(InstrType::R, "add"),
            Token::Ctrl("$"),
            Token::Num(10),
            Token::Num(5),
        ];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_comment() {
        let lex = lexer();

        let input = r#"
            // This is a comment
            add $10 5
            /* This is also a comment
            addi 10 5
            */
        "#;

        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Instr(InstrType::R, "add"),
            Token::Ctrl("$"),
            Token::Num(10),
            Token::Num(5),
        ];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_function() {
        let lex = lexer();

        let input = r#"
            fn test_function(var1, var2) -> out {}
        "#;

        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Fn,
            Token::Ident("test_function"),
            Token::Ctrl("("),
            Token::Ident("var1"),
            Token::Ctrl(","),
            Token::Ident("var2"),
            Token::Ctrl(")"),
            Token::Ctrl("->"),
            Token::Ident("out"),
            Token::Ctrl("{"),
            Token::Ctrl("}"),
        ];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_words() {
        let lex = lexer();

        let input = "macro";
        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![Token::Macro];

        assert_eq!(res, desired);

        let input = "inline";
        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![Token::Inline];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_expression() {
        let lex = lexer();

        let input = "(5 * 5 - 3)";
        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Ctrl("("),
            Token::Num(5),
            Token::Op("*"),
            Token::Num(5),
            Token::Op("-"),
            Token::Num(3),
            Token::Ctrl(")"),
        ];

        assert_eq!(res, desired);
    }
}
