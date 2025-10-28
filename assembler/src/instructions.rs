use strum_macros::EnumCount;

#[derive(Debug)]
pub enum InstructionType {
    RType { opcode: [u8; 8] },
    IType { opcode: [u8; 4] },
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct Register(u8);

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct Immediate(u8);

#[allow(clippy::upper_case_acronyms)]
#[derive(EnumCount)]
pub enum Instruction {
    ADD { src: Register, dest: Register },
    ADDU { src: Register, dest: Register },
    ADDC { src: Register, dest: Register },
    ADDCU { src: Register, dest: Register },
    SUB { src: Register, dest: Register },
    CMP { src: Register, dest: Register },
    AND { src: Register, dest: Register },
    OR { src: Register, dest: Register },
    XOR { src: Register, dest: Register },
    NOT { src: Register, dest: Register },
    LSH { src: Register, dest: Register },
    ASH { src: Register, dest: Register },
    NOP,

    ADDI { src: Register, imm: Immediate },
    ADDUI { src: Register, imm: Immediate },
    ADDCI { src: Register, imm: Immediate },
    ADDCUI { src: Register, imm: Immediate },
    SUBI { src: Register, imm: Immediate },
    CMPI { src: Register, imm: Immediate },
    LSHI { src: Register, imm: Immediate },
    ASHI { src: Register, imm: Immediate },
}

impl InstructionType {
    pub fn opcode(&self) -> &[u8] {
        match &self {
            InstructionType::RType { opcode } => opcode,
            InstructionType::IType { opcode } => opcode,
        }
    }
}

impl Instruction {
    pub fn instruction_type(&self) -> InstructionType {
        use Instruction::*;

        let instruction = self;

        match instruction {
            ADD { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 0, 0, 0, 0],
            },
            ADDU { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 0, 0, 0, 1],
            },
            ADDC { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 0, 0, 1, 0],
            },
            ADDCU { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 0, 0, 1, 1],
            },
            SUB { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 0, 1, 0, 1],
            },
            CMP { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 0, 1, 1, 0],
            },
            AND { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 1, 0, 0, 0],
            },
            OR { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 1, 0, 0, 1],
            },
            XOR { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 1, 0, 1, 0],
            },
            NOT { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 1, 0, 1, 1],
            },
            LSH { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 1, 1, 0, 0],
            },
            ASH { .. } => InstructionType::RType {
                opcode: [0, 0, 0, 0, 1, 1, 0, 1],
            },
            NOP => InstructionType::RType {
                opcode: [0, 0, 0, 0, 1, 1, 1, 0],
            },
            ADDI { .. } => InstructionType::IType {
                opcode: [0, 0, 0, 1],
            },
            ADDUI { .. } => InstructionType::IType {
                opcode: [0, 0, 1, 0],
            },
            ADDCI { .. } => InstructionType::IType {
                opcode: [0, 0, 1, 1],
            },
            ADDCUI { .. } => InstructionType::IType {
                opcode: [0, 1, 0, 0],
            },
            SUBI { .. } => InstructionType::IType {
                opcode: [0, 1, 0, 1],
            },
            CMPI { .. } => InstructionType::IType {
                opcode: [0, 1, 1, 0],
            },
            LSHI { .. } => InstructionType::IType {
                opcode: [1, 0, 0, 0],
            },
            ASHI { .. } => InstructionType::IType {
                opcode: [1, 0, 0, 1],
            },
        }
    }
}

#[cfg(test)]
mod tests {
    use std::collections::HashSet;

    use strum::EnumCount;

    use super::*;

    #[test]
    fn unique_opcodes() {
        let samples: &[Instruction] = &[
            Instruction::ADD {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::ADDU {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::ADDC {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::ADDCU {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::SUB {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::CMP {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::AND {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::OR {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::XOR {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::NOT {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::LSH {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::ASH {
                src: Register(0),
                dest: Register(1),
            },
            Instruction::NOP,
            Instruction::ADDI {
                src: Register(0),
                imm: Immediate(1),
            },
            Instruction::ADDUI {
                src: Register(0),
                imm: Immediate(1),
            },
            Instruction::ADDCI {
                src: Register(0),
                imm: Immediate(1),
            },
            Instruction::ADDCUI {
                src: Register(0),
                imm: Immediate(1),
            },
            Instruction::SUBI {
                src: Register(0),
                imm: Immediate(1),
            },
            Instruction::CMPI {
                src: Register(0),
                imm: Immediate(1),
            },
            Instruction::LSHI {
                src: Register(0),
                imm: Immediate(1),
            },
            Instruction::ASHI {
                src: Register(0),
                imm: Immediate(1),
            },
        ];

        assert!(
            Instruction::COUNT == samples.len(),
            "Not all instructions tested"
        );

        let mut seen = HashSet::new();
        for ins in samples {
            let ty = ins.instruction_type();
            let opcode = ty.opcode();

            assert!(
                seen.insert(opcode.to_vec()),
                "duplicate opcode: {:?}",
                opcode
            );
        }
    }
}
