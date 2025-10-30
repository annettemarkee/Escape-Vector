use enum_discriminant::discriminant;
use strum_macros::EnumCount;

#[discriminant(u8)]
pub enum RInstruction {
    Add = 0b00000000u8,
    Addu = 0b00000001u8,
    Addc = 0b00000010u8,
    Addcu = 0b00000011u8,
    Sub = 0b00000101u8,
    Cmp = 0b00000110u8,
    And = 0b00001000u8,
    Or = 0b00001001u8,
    Xor = 0b00001010u8,
    Not = 0b00001011u8,
    Lsh = 0b00001100u8,
    Ash = 0b00001101u8,
    Nop = 0b00001110u8,
}

#[discriminant(u8)]
pub enum IInstruction {
    Addi = 0b0001u8,
    Addui = 0b0010u8,
    Addci = 0b0011u8,
    Addcui = 0b0100u8,
    Subi = 0b0101u8,
    Cmpi = 0b0110u8,
    Lshi = 0b1000u8,
    Ashi = 0b1001u8,
}

impl RInstruction {
    pub fn opcode(&self) -> u8 {
        self.discriminant()
    }
}

impl IInstruction {
    pub fn opcode(&self) -> u8 {
        self.discriminant()
    }
}

impl TryFrom<String> for RInstruction {
    type Error = anyhow::Error;

    fn try_from(value: String) -> Result<Self, Self::Error> {
        match value.as_str() {
            "add" => Ok(RInstruction::Add),
            "addu" => Ok(RInstruction::Addu),
            "sub" => Ok(RInstruction::Sub),
            _ => Err(anyhow::anyhow!("No instruction named: '{}'", value)),
        }
    }
}

impl TryFrom<String> for IInstruction {
    type Error = anyhow::Error;

    fn try_from(value: String) -> Result<Self, Self::Error> {
        match value.as_str() {
            "addi" => Ok(IInstruction::Addi),
            "addui" => Ok(IInstruction::Addui),
            "addci" => Ok(IInstruction::Addci),
            "addcui" => Ok(IInstruction::Addcui),
            "subi" => Ok(IInstruction::Subi),
            _ => Err(anyhow::anyhow!("No instruction name: '{}'", value)),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn few_opcode_check() {
        assert_eq!(RInstruction::Add.opcode(), 0b00000000u8);
        assert_eq!(RInstruction::Addu.opcode(), 0b00000001u8);
        assert_eq!(RInstruction::Cmp.opcode(), 0b00000110u8);
    }
}
