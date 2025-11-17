use std::collections::HashMap;

use indexmap::IndexMap;

use crate::asm::{
    param::Parameters,
    parser::{Function, Inline, Value},
    symbols::SymbolTable,
};

#[derive(Clone, Debug, PartialEq)]
pub enum EvalType {
    Final,
    Sizing,
}

#[derive(Clone)]
pub struct EvalFields<'src> {
    pub parameters: &'src Parameters,
    pub table: &'src SymbolTable<'src>,
    pub const_variables: &'src HashMap<&'src str, Value>,
    pub context: EvalType,
    pub inline_functions: &'src IndexMap<&'src str, Inline<'src>>,
    pub functions: &'src HashMap<&'src str, Function<'src>>,
}
