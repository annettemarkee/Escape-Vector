pub(super) struct Parameters {
    pub(super) stack_reg: u8,
    pub(super) callee_saved: Vec<u8>,
    pub(super) caller_saved: Vec<u8>,
}

impl Default for Parameters {
    fn default() -> Self {
        Self {
            stack_reg: 15,
            callee_saved: (0..=6u8).collect(),
            caller_saved: (7..=13u8).collect(),
        }
    }
}
