use enum_discriminant::discriminant;

#[discriminant(u8)]
#[derive(Debug, PartialEq)]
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
    Load = 0b00001111u8,
    Store = 0b00000111u8,
}

#[discriminant(u8)]
#[derive(Debug, PartialEq)]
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

#[discriminant(u16)]
#[derive(Debug, PartialEq)]
pub enum NInstruction {
    Nop = 0b0000111000000000u16,
    Halt = 0b1111111100000000u16,
}

#[discriminant(u16)]
#[derive(Debug, PartialEq)]
pub enum SInstruction {
    Jmpa = 0b111100000000u16,
    Be = 0b111100010010u16,
    Bne = 0b111100100010u16,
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

impl NInstruction {
    pub fn opcode(&self) -> u16 {
        self.discriminant()
    }
}

impl SInstruction {
    pub fn opcode(&self) -> u16 {
        self.discriminant()
    }
}

impl TryFrom<&str> for RInstruction {
    type Error = anyhow::Error;

    fn try_from(value: &str) -> Result<Self, Self::Error> {
        match value {
            "add" => Ok(RInstruction::Add),
            "addu" => Ok(RInstruction::Addu),
            "addc" => Ok(RInstruction::Addc),
            "addcu" => Ok(RInstruction::Addcu),
            "sub" => Ok(RInstruction::Sub),
            "cmp" => Ok(RInstruction::Cmp),
            "and" => Ok(RInstruction::And),
            "or" => Ok(RInstruction::Or),
            "xor" => Ok(RInstruction::Xor),
            "not" => Ok(RInstruction::Not),
            "lsh" => Ok(RInstruction::Lsh),
            "ash" => Ok(RInstruction::Ash),
            "load" => Ok(RInstruction::Load),
            "stor" => Ok(RInstruction::Store),
            _ => Err(anyhow::anyhow!("No instruction named: '{}'", value)),
        }
    }
}

impl TryFrom<&str> for IInstruction {
    type Error = anyhow::Error;

    fn try_from(value: &str) -> Result<Self, Self::Error> {
        match value {
            "addi" => Ok(IInstruction::Addi),
            "addui" => Ok(IInstruction::Addui),
            "addci" => Ok(IInstruction::Addci),
            "addcui" => Ok(IInstruction::Addcui),
            "subi" => Ok(IInstruction::Subi),
            "cmpi" => Ok(IInstruction::Cmpi),
            "lshi" => Ok(IInstruction::Lshi),
            "ashi" => Ok(IInstruction::Ashi),
            _ => Err(anyhow::anyhow!("No instruction name: '{}'", value)),
        }
    }
}

impl TryFrom<&str> for NInstruction {
    type Error = anyhow::Error;

    fn try_from(value: &str) -> Result<Self, Self::Error> {
        match value {
            "nop" => Ok(NInstruction::Nop),
            "halt" => Ok(NInstruction::Halt),
            _ => Err(anyhow::anyhow!("No instruction name: '{}'", value)),
        }
    }
}

impl TryFrom<&str> for SInstruction {
    type Error = anyhow::Error;

    fn try_from(value: &str) -> Result<Self, Self::Error> {
        match value {
            "jmpa" => Ok(SInstruction::Jmpa),
            "be" => Ok(SInstruction::Be),
            "bne" => Ok(SInstruction::Bne),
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
