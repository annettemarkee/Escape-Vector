use anyhow::Result;
use ariadne::{Color, Label, Report, ReportKind, Source};
use chumsky::{prelude::*, text::Char};

use crate::instructions::{IInstruction, RInstruction};

// A few type definitions to be used by our parsers below
pub type Span = SimpleSpan;
pub type Spanned<T> = (T, Span);

#[derive(Clone, Debug, PartialEq)]
enum InstrType {
    RType,
    IType,
}

#[derive(Clone, Debug, PartialEq)]
enum Token<'src> {
    Op(&'src str),
    Ctrl(&'src str),
    Num(i64),
    Ident(&'src str),
    Type(&'src str),
    Instr(InstrType, &'src str),
    Inline,
    Macro,
    Fn,
    Const,
    Let,
    Set,
    If,
    Else,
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

    choice((hex_num, bin_num, oct_num, plain_num))
}

fn lexer<'src>()
-> impl Parser<'src, &'src str, Vec<Spanned<Token<'src>>>, extra::Err<Rich<'src, char, Span>>> {
    let num = num_lexer();

    let op = one_of("+*-/!=<>^&|")
        .repeated()
        .at_least(1)
        .to_slice()
        .map(Token::Op);

    let ident = text::ascii::ident().map(|ident: &str| match ident {
        "add" | "addu" | "addcu" | "sub" | "cmp" | "and" | "or" | "xor" | "not" | "lsh" | "ash" => {
            Token::Instr(InstrType::RType, ident)
        }
        "addi" | "addui" | "addci" | "addcui" | "subi" | "cmpi" | "lshi" | "rshi" => {
            Token::Instr(InstrType::IType, ident)
        }
        "reg" | "int" => Token::Type(ident),
        "if" => Token::If,
        "else" => Token::Else,
        "macro" => Token::Macro,
        "inline" => Token::Inline,
        "fn" => Token::Fn,
        "const" => Token::Const,
        "let" => Token::Let,
        "set" => Token::Set,
        _ => Token::Ident(ident),
    });

    // ["(", ")", "[", "]", "{", "}", ";", ",", "$", ":", "->"]

    let ctrl =
        choice(["(", ")", "[", "]", "{", "}", ";", ",", "$", ":", "->"].map(just)).map(Token::Ctrl);

    let token = num.or(ctrl).or(op).or(ident);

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
}

#[derive(Debug, PartialEq, Clone, Copy, Hash)]
pub struct MachineCode(u16);

impl From<MachineCode> for u16 {
    fn from(mc: MachineCode) -> Self {
        mc.0
    }
}

#[derive(Debug, PartialEq)]
struct Reg(u8);

#[derive(Debug, PartialEq)]
struct Imm(u8);

#[derive(Debug, PartialEq)]
enum Instr<'src> {
    OpR {
        name: &'src str,
        dest: Reg,
        src: Reg,
    },
    OpI {
        name: &'src str,
        dest: Reg,
        imm: Imm,
    },
    Comment,
}

#[allow(clippy::let_and_return)]
fn parser<'src>() -> impl Parser<'src, &'src str, Vec<Instr<'src>>, extra::Err<Rich<'src, char>>> {
    let multiline_comment = just("/*")
        .ignore_then(any().and_is(just("*/").not()).repeated())
        .then_ignore(just("*/"))
        .map(|_| Instr::Comment)
        .padded();

    let inline_comment = just("//")
        .ignore_then(any().and_is(just("\n").not()).repeated())
        .map(|_| Instr::Comment)
        .padded();

    let instr = {
        let spaces = any().filter(|c: &char| *c == ' ').repeated().at_least(1);

        let reg = just("$")
            .ignore_then(text::int(10))
            .map(|s: &str| Reg(s.parse().unwrap()));

        let imm = text::int(10).map(|s: &str| Imm(s.parse().unwrap()));

        let rtype = choice(
            [
                "add", "addu", "addcu", "sub", "cmp", "and", "or", "xor", "not", "lsh", "ash",
            ]
            .map(text::ascii::keyword),
        )
        .then_ignore(spaces)
        .then(reg)
        .then_ignore(spaces)
        .then(reg)
        .then_ignore(just(";").padded())
        .map(|((name, dest), src)| Instr::OpR { name, dest, src });

        let itype = choice(
            [
                "addi", "addui", "addci", "addcui", "subi", "cmpi", "lshi", "rshi",
            ]
            .map(text::ascii::keyword),
        )
        .then_ignore(spaces)
        .then(reg)
        .then_ignore(spaces)
        .then(imm)
        .then_ignore(just(";").padded())
        .map(|((name, dest), imm)| Instr::OpI { name, dest, imm });

        rtype
            .or(itype)
            .or(inline_comment)
            .or(multiline_comment)
            .padded()
    };
    instr.repeated().collect()
}

pub fn parse_language<'src>(src: String) -> Result<Vec<MachineCode>> {
    let (instrs, errs) = parser().parse(&src).into_output_errors();

    errs.into_iter().for_each(|e| {
        Report::build(ReportKind::Error, ((), e.span().into_range()))
            .with_config(ariadne::Config::new().with_index_type(ariadne::IndexType::Byte))
            .with_message(e.to_string())
            .with_label(
                Label::new(((), e.span().into_range()))
                    .with_message(e.reason().to_string())
                    .with_color(Color::Red),
            )
            .finish()
            .print(Source::from(&src))
            .unwrap()
    });

    let instrs = instrs
        .map(Ok)
        .unwrap_or(Err(anyhow::anyhow!("Language failed to parse")))?;

    Ok(evaluate_language(instrs))
}

fn evaluate_instr<'src>(instr: &Instr<'src>) -> Option<MachineCode> {
    match instr {
        Instr::Comment => None,
        Instr::OpR { name, dest, src } => {
            let instr_type: RInstruction = name.to_string().try_into().unwrap();
            // [opcode 8] [src 4] [dest 4]
            let instruction: u16 =
                ((instr_type.opcode() as u16) << 8) + ((src.0 as u16) << 4) + (dest.0 as u16);
            Some(MachineCode(instruction))
        }
        Instr::OpI { name, dest, imm } => {
            let instr_type: IInstruction = name.to_string().try_into().unwrap();

            // [opcode 4] [imm 8] [dest]
            let instruction: u16 =
                ((instr_type.opcode() as u16) << 12) + ((imm.0 as u16) << 4) + (dest.0 as u16);
            Some(MachineCode(instruction))
        }
    }
}

fn evaluate_language<'src>(instr: Vec<Instr<'src>>) -> Vec<MachineCode> {
    instr.iter().filter_map(evaluate_instr).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn src_dest_order() {
        let src = r"
            add $1 $2;
        ";
        let output = parser().parse(src).into_output();
        assert!(output.is_some());
        let result = output.unwrap();

        assert_eq!(result.len(), 1);
        let instr = result.first().unwrap();
        let expected = Instr::OpR {
            name: "add",
            dest: Reg(1),
            src: Reg(2),
        };
        assert_eq!(*instr, expected);
    }

    #[test]
    fn singleline_comment() {
        let src = r"
        // Here is a comment
            add $1 $2; // Hello this is a comment
        // Here is also comment
        ";
        let result = parser().parse(src).into_output().unwrap();

        let code = evaluate_language(result);

        assert_eq!(code, vec![MachineCode(0b0000000000100001u16)]);
    }

    #[test]
    fn multiline_comment() {
        let src = r"
        /* Here is a comment */
            add $1 $2; /* Hello 
            this is a comment
            */
        // Here is also comment
        ";
        let result = parser().parse(src).into_output().unwrap();

        let code = evaluate_language(result);

        assert_eq!(code, vec![MachineCode(0b0000000000100001u16)]);
    }

    #[test]
    fn comment_all() {
        let src = r"
        /* Here is a comment
            add $1 $2; Hello 
            this is (in) a comment

            */
        ";
        let result = parser().parse(src).into_output().unwrap();

        let code = evaluate_language(result);

        assert!(code.is_empty());
    }

    #[test]
    fn simple_machinecode() {
        let src = r"
            add $1 $2;
        ";
        let output = parser().parse(src).into_output();
        let result = output.unwrap();

        let code = evaluate_language(result);

        assert_eq!(code, vec![MachineCode(0b0000000000100001u16)]);
    }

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
            Token::Instr(InstrType::IType, "addi"),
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
            Token::Instr(InstrType::RType, "add"),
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
            Token::Instr(InstrType::RType, "add"),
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
            fn test_function(var1: reg, var2: reg) -> out {}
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
            Token::Ctrl(":"),
            Token::Type("reg"),
            Token::Ctrl(","),
            Token::Ident("var2"),
            Token::Ctrl(":"),
            Token::Type("reg"),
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
