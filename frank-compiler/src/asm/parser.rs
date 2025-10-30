use anyhow::Result;
use ariadne::{Color, Label, Report, ReportKind, Source};
use chumsky::prelude::*;

use crate::instructions::{IInstruction, RInstruction};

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
}
