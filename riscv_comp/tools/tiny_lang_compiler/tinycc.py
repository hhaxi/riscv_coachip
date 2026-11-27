#!/usr/bin/env python3
from __future__ import annotations

import argparse
import dataclasses
import pathlib
import re
import sys
from typing import Iterable


class CompileError(Exception):
    pass


@dataclasses.dataclass(frozen=True)
class Token:
    kind: str
    value: str
    line: int
    col: int


TOKEN_RE = re.compile(
    r"(?P<NUMBER>0[xX][0-9a-fA-F]+|\d+)"
    r"|(?P<ID>[A-Za-z_][A-Za-z0-9_]*)"
    r"|(?P<OP>==|!=|<<|>>|[+\-&|^=;(),{}])"
    r"|(?P<WS>[ \t\r\n]+)"
    r"|(?P<MISMATCH>.)"
)

KEYWORDS = {"if", "else", "while", "store", "load", "halt"}


def strip_comments(source: str) -> str:
    out = []
    for line in source.splitlines():
        hash_pos = line.find("#")
        slash_pos = line.find("//")
        cuts = [p for p in (hash_pos, slash_pos) if p >= 0]
        if cuts:
            line = line[: min(cuts)]
        out.append(line)
    return "\n".join(out)


def tokenize(source: str) -> list[Token]:
    source = strip_comments(source)
    tokens: list[Token] = []
    line = 1
    col = 1
    for match in TOKEN_RE.finditer(source):
        kind = match.lastgroup or "MISMATCH"
        value = match.group()
        if kind == "WS":
            line_inc = value.count("\n")
            if line_inc:
                line += line_inc
                col = len(value.rsplit("\n", 1)[-1]) + 1
            else:
                col += len(value)
            continue
        if kind == "MISMATCH":
            raise CompileError(f"unexpected character {value!r} at {line}:{col}")
        if kind == "ID" and value in KEYWORDS:
            kind = value.upper()
        tokens.append(Token(kind, value, line, col))
        col += len(value)
    tokens.append(Token("EOF", "", line, col))
    return tokens


@dataclasses.dataclass(frozen=True)
class Number:
    value: int


@dataclasses.dataclass(frozen=True)
class Var:
    name: str


@dataclasses.dataclass(frozen=True)
class Load:
    addr: object


@dataclasses.dataclass(frozen=True)
class BinOp:
    op: str
    left: object
    right: object


@dataclasses.dataclass(frozen=True)
class Cond:
    op: str
    left: object
    right: object


@dataclasses.dataclass(frozen=True)
class Assign:
    name: str
    expr: object


@dataclasses.dataclass(frozen=True)
class Store:
    addr: object
    value: object


@dataclasses.dataclass(frozen=True)
class If:
    cond: Cond
    then_body: list[object]
    else_body: list[object]


@dataclasses.dataclass(frozen=True)
class While:
    cond: Cond
    body: list[object]


@dataclasses.dataclass(frozen=True)
class Halt:
    pass


class Parser:
    PRECEDENCE = {
        "|": 1,
        "^": 2,
        "&": 3,
        "<<": 4,
        ">>": 4,
        "+": 5,
        "-": 5,
    }

    def __init__(self, tokens: list[Token]):
        self.tokens = tokens
        self.pos = 0

    def current(self) -> Token:
        return self.tokens[self.pos]

    def accept(self, value_or_kind: str) -> Token | None:
        tok = self.current()
        if tok.kind == value_or_kind or tok.value == value_or_kind:
            self.pos += 1
            return tok
        return None

    def expect(self, value_or_kind: str) -> Token:
        tok = self.accept(value_or_kind)
        if tok is None:
            cur = self.current()
            raise CompileError(f"expected {value_or_kind!r} at {cur.line}:{cur.col}, got {cur.value!r}")
        return tok

    def parse_program(self) -> list[object]:
        stmts = []
        while self.current().kind != "EOF":
            stmts.append(self.parse_stmt())
        return stmts

    def parse_stmt(self) -> object:
        tok = self.current()
        if tok.kind == "ID":
            name = self.expect("ID").value
            self.expect("=")
            expr = self.parse_expr()
            self.expect(";")
            return Assign(name, expr)
        if tok.kind == "STORE":
            self.expect("STORE")
            self.expect("(")
            addr = self.parse_expr()
            self.expect(",")
            value = self.parse_expr()
            self.expect(")")
            self.expect(";")
            return Store(addr, value)
        if tok.kind == "IF":
            self.expect("IF")
            cond = self.parse_cond()
            then_body = self.parse_block()
            else_body: list[object] = []
            if self.accept("ELSE"):
                else_body = self.parse_block()
            return If(cond, then_body, else_body)
        if tok.kind == "WHILE":
            self.expect("WHILE")
            cond = self.parse_cond()
            body = self.parse_block()
            return While(cond, body)
        if tok.kind == "HALT":
            self.expect("HALT")
            self.expect(";")
            return Halt()
        raise CompileError(f"unexpected token {tok.value!r} at {tok.line}:{tok.col}")

    def parse_block(self) -> list[object]:
        self.expect("{")
        body = []
        while not self.accept("}"):
            if self.current().kind == "EOF":
                raise CompileError("unterminated block")
            body.append(self.parse_stmt())
        return body

    def parse_cond(self) -> Cond:
        left = self.parse_expr()
        tok = self.current()
        if tok.value not in ("==", "!="):
            raise CompileError(f"expected comparison at {tok.line}:{tok.col}")
        self.pos += 1
        right = self.parse_expr()
        return Cond(tok.value, left, right)

    def parse_expr(self, min_prec: int = 1) -> object:
        left = self.parse_primary()
        while True:
            tok = self.current()
            prec = self.PRECEDENCE.get(tok.value)
            if prec is None or prec < min_prec:
                break
            self.pos += 1
            right = self.parse_expr(prec + 1)
            left = BinOp(tok.value, left, right)
        return left

    def parse_primary(self) -> object:
        tok = self.current()
        if tok.kind == "NUMBER":
            self.pos += 1
            return Number(int(tok.value, 0))
        if tok.kind == "ID":
            self.pos += 1
            return Var(tok.value)
        if tok.kind == "LOAD":
            self.expect("LOAD")
            self.expect("(")
            addr = self.parse_expr()
            self.expect(")")
            return Load(addr)
        if tok.value == "-":
            self.pos += 1
            return BinOp("-", Number(0), self.parse_primary())
        if tok.value == "(":
            self.expect("(")
            expr = self.parse_expr()
            self.expect(")")
            return expr
        raise CompileError(f"expected expression at {tok.line}:{tok.col}, got {tok.value!r}")


@dataclasses.dataclass(frozen=True)
class Label:
    name: str


@dataclasses.dataclass(frozen=True)
class Inst:
    op: str
    args: tuple[object, ...]


@dataclasses.dataclass(frozen=True)
class CompileResult:
    asm: str
    hex_words: list[str]
    machine_words: list[int]
    variables: dict[str, int]


def reg_name(reg: int) -> str:
    return f"x{reg}"


class CodeGen:
    VAR_REGS = list(range(5, 29))
    TMP0 = 29
    TMP1 = 30
    TMP2 = 31

    R_OPS = {
        "+": "add",
        "-": "sub",
        "&": "and",
        "|": "or",
        "^": "xor",
        "<<": "sll",
        ">>": "srl",
    }

    def __init__(self, auto_halt: bool = True):
        self.auto_halt = auto_halt
        self.variables: dict[str, int] = {}
        self.lines: list[Label | Inst] = []
        self.label_id = 0

    def compile(self, stmts: list[object]) -> CompileResult:
        for stmt in stmts:
            self.compile_stmt(stmt)
        if self.auto_halt and (not stmts or not isinstance(stmts[-1], Halt)):
            self.emit("jal", 0, 0)

        asm = format_asm(self.lines)
        words = assemble(self.lines)
        return CompileResult(
            asm=asm,
            hex_words=[f"{word:08x}" for word in words],
            machine_words=words,
            variables=dict(self.variables),
        )

    def new_label(self, prefix: str) -> str:
        name = f".L{prefix}_{self.label_id}"
        self.label_id += 1
        return name

    def emit(self, op: str, *args: object) -> None:
        self.lines.append(Inst(op, tuple(args)))

    def label(self, name: str) -> None:
        self.lines.append(Label(name))

    def var_reg(self, name: str) -> int:
        if name not in self.variables:
            if len(self.variables) >= len(self.VAR_REGS):
                raise CompileError("too many variables for x5-x28 allocation")
            self.variables[name] = self.VAR_REGS[len(self.variables)]
        return self.variables[name]

    def compile_stmt(self, stmt: object) -> None:
        if isinstance(stmt, Assign):
            self.compile_expr(stmt.expr, self.var_reg(stmt.name))
        elif isinstance(stmt, Store):
            self.compile_store(stmt)
        elif isinstance(stmt, If):
            self.compile_if(stmt)
        elif isinstance(stmt, While):
            self.compile_while(stmt)
        elif isinstance(stmt, Halt):
            self.emit("jal", 0, 0)
        else:
            raise CompileError(f"unsupported statement: {stmt!r}")

    def compile_if(self, stmt: If) -> None:
        false_label = self.new_label("else" if stmt.else_body else "ifend")
        end_label = self.new_label("ifend") if stmt.else_body else false_label
        self.emit_branch_if_false(stmt.cond, false_label)
        for child in stmt.then_body:
            self.compile_stmt(child)
        if stmt.else_body:
            self.emit("jal", 0, end_label)
            self.label(false_label)
            for child in stmt.else_body:
                self.compile_stmt(child)
            self.label(end_label)
        else:
            self.label(false_label)

    def compile_while(self, stmt: While) -> None:
        start = self.new_label("while")
        end = self.new_label("wend")
        self.label(start)
        self.emit_branch_if_false(stmt.cond, end)
        for child in stmt.body:
            self.compile_stmt(child)
        self.emit("jal", 0, start)
        self.label(end)

    def emit_branch_if_false(self, cond: Cond, false_label: str) -> None:
        lhs = self.read_reg(cond.left, self.TMP0)
        rhs = self.read_reg(cond.right, self.TMP1 if lhs != self.TMP1 else self.TMP2)
        if cond.op == "==":
            self.emit("bne", lhs, rhs, false_label)
        elif cond.op == "!=":
            self.emit("beq", lhs, rhs, false_label)
        else:
            raise CompileError(f"unsupported comparison {cond.op!r}")

    def compile_store(self, stmt: Store) -> None:
        value_reg = self.read_reg(stmt.value, self.TMP0)
        if isinstance(stmt.addr, Number):
            check_simm12(stmt.addr.value, "store offset")
            self.emit("sw", value_reg, stmt.addr.value, 0)
        else:
            addr_reg = self.read_reg(stmt.addr, self.TMP1 if value_reg != self.TMP1 else self.TMP2)
            self.emit("sw", value_reg, 0, addr_reg)

    def read_reg(self, expr: object, temp: int) -> int:
        if isinstance(expr, Var):
            return self.var_reg(expr.name)
        self.compile_expr(expr, temp)
        return temp

    def compile_expr(self, expr: object, target: int) -> None:
        if isinstance(expr, Number):
            self.emit_li(target, expr.value)
        elif isinstance(expr, Var):
            src = self.var_reg(expr.name)
            if src != target:
                self.emit("addi", target, src, 0)
        elif isinstance(expr, Load):
            self.compile_load(expr, target)
        elif isinstance(expr, BinOp):
            self.compile_binop(expr, target)
        else:
            raise CompileError(f"unsupported expression: {expr!r}")

    def compile_load(self, expr: Load, target: int) -> None:
        if isinstance(expr.addr, Number):
            check_simm12(expr.addr.value, "load offset")
            self.emit("lw", target, expr.addr.value, 0)
        else:
            addr_reg = self.read_reg(expr.addr, self.TMP1 if target != self.TMP1 else self.TMP2)
            self.emit("lw", target, 0, addr_reg)

    def compile_binop(self, expr: BinOp, target: int) -> None:
        if isinstance(expr.right, Number) and expr.op in ("+", "-", "|"):
            lhs = self.read_reg(expr.left, target)
            imm = expr.right.value if expr.op != "-" else -expr.right.value
            if expr.op in ("+", "-"):
                check_simm12(imm, "addi immediate")
                self.emit("addi", target, lhs, imm)
            else:
                check_simm12(imm, "ori immediate")
                self.emit("ori", target, lhs, imm)
            return

        if isinstance(expr.left, Var):
            lhs = self.var_reg(expr.left.name)
            rhs_temp = self.TMP1 if lhs != self.TMP1 else self.TMP2
            rhs = self.read_reg(expr.right, rhs_temp)
            op = self.R_OPS.get(expr.op)
            if op is None:
                raise CompileError(f"unsupported operator {expr.op!r}")
            self.emit(op, target, lhs, rhs)
            return

        self.compile_expr(expr.left, target)
        rhs_temp = self.TMP1 if target != self.TMP1 else self.TMP2
        rhs = self.read_reg(expr.right, rhs_temp)
        op = self.R_OPS.get(expr.op)
        if op is None:
            raise CompileError(f"unsupported operator {expr.op!r}")
        self.emit(op, target, target, rhs)

    def emit_li(self, reg: int, imm: int) -> None:
        check_simm12(imm, "integer literal")
        self.emit("addi", reg, 0, imm)


def check_simm12(value: int, what: str) -> None:
    if value < -2048 or value > 2047:
        raise CompileError(f"{what} {value} does not fit signed 12-bit immediate")


def format_asm(lines: Iterable[Label | Inst]) -> str:
    rendered = []
    for line in lines:
        if isinstance(line, Label):
            rendered.append(f"{line.name}:")
        else:
            rendered.append(f"  {format_inst(line)}")
    return "\n".join(rendered) + "\n"


def format_inst(inst: Inst) -> str:
    op = inst.op
    args = inst.args
    if op in R_FUNCTS:
        return f"{op} {reg_name(args[0])}, {reg_name(args[1])}, {reg_name(args[2])}"
    if op in ("addi", "ori"):
        return f"{op} {reg_name(args[0])}, {reg_name(args[1])}, {args[2]}"
    if op == "lw":
        return f"lw {reg_name(args[0])}, {args[1]}({reg_name(args[2])})"
    if op == "sw":
        return f"sw {reg_name(args[0])}, {args[1]}({reg_name(args[2])})"
    if op in ("beq", "bne"):
        return f"{op} {reg_name(args[0])}, {reg_name(args[1])}, {args[2]}"
    if op == "jal":
        return f"jal {reg_name(args[0])}, {args[1]}"
    if op == "jalr":
        return f"jalr {reg_name(args[0])}, {args[1]}({reg_name(args[2])})"
    raise CompileError(f"cannot format instruction {inst!r}")


R_FUNCTS = {
    "add": (0x00, 0x0),
    "sub": (0x20, 0x0),
    "sll": (0x00, 0x1),
    "xor": (0x00, 0x4),
    "srl": (0x00, 0x5),
    "sra": (0x20, 0x5),
    "or": (0x00, 0x6),
    "and": (0x00, 0x7),
}


def assemble(lines: list[Label | Inst]) -> list[int]:
    labels: dict[str, int] = {}
    pc = 0
    for line in lines:
        if isinstance(line, Label):
            labels[line.name] = pc
        else:
            pc += 4

    words = []
    pc = 0
    for line in lines:
        if isinstance(line, Label):
            continue
        words.append(encode_inst(line, pc, labels))
        pc += 4
    return words


def resolve_target(target: object, pc: int, labels: dict[str, int]) -> int:
    if isinstance(target, str):
        if target not in labels:
            raise CompileError(f"unknown label {target}")
        return labels[target] - pc
    if isinstance(target, int):
        return target
    raise CompileError(f"bad branch target {target!r}")


def encode_inst(inst: Inst, pc: int, labels: dict[str, int]) -> int:
    op = inst.op
    a = inst.args
    if op in R_FUNCTS:
        funct7, funct3 = R_FUNCTS[op]
        return encode_r(funct7, int(a[2]), int(a[1]), funct3, int(a[0]), 0x33)
    if op == "addi":
        return encode_i(int(a[2]), int(a[1]), 0x0, int(a[0]), 0x13)
    if op == "ori":
        return encode_i(int(a[2]), int(a[1]), 0x6, int(a[0]), 0x13)
    if op == "lw":
        return encode_i(int(a[1]), int(a[2]), 0x2, int(a[0]), 0x03)
    if op == "jalr":
        return encode_i(int(a[1]), int(a[2]), 0x0, int(a[0]), 0x67)
    if op == "sw":
        return encode_s(int(a[1]), int(a[0]), int(a[2]), 0x2, 0x23)
    if op == "beq":
        return encode_b(resolve_target(a[2], pc, labels), int(a[1]), int(a[0]), 0x0, 0x63)
    if op == "bne":
        return encode_b(resolve_target(a[2], pc, labels), int(a[1]), int(a[0]), 0x1, 0x63)
    if op == "jal":
        return encode_j(resolve_target(a[1], pc, labels), int(a[0]), 0x6F)
    raise CompileError(f"unsupported assembly op {op!r}")


def check_reg(reg: int) -> None:
    if reg < 0 or reg > 31:
        raise CompileError(f"bad register x{reg}")


def encode_r(funct7: int, rs2: int, rs1: int, funct3: int, rd: int, opcode: int) -> int:
    for reg in (rd, rs1, rs2):
        check_reg(reg)
    return ((funct7 & 0x7F) << 25) | (rs2 << 20) | (rs1 << 15) | ((funct3 & 7) << 12) | (rd << 7) | opcode


def encode_i(imm: int, rs1: int, funct3: int, rd: int, opcode: int) -> int:
    check_simm12(imm, "I immediate")
    for reg in (rd, rs1):
        check_reg(reg)
    return ((imm & 0xFFF) << 20) | (rs1 << 15) | ((funct3 & 7) << 12) | (rd << 7) | opcode


def encode_s(imm: int, rs2: int, rs1: int, funct3: int, opcode: int) -> int:
    check_simm12(imm, "S immediate")
    for reg in (rs1, rs2):
        check_reg(reg)
    imm12 = imm & 0xFFF
    return ((imm12 >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | ((funct3 & 7) << 12) | ((imm12 & 0x1F) << 7) | opcode


def encode_b(imm: int, rs2: int, rs1: int, funct3: int, opcode: int) -> int:
    if imm % 2 != 0 or imm < -4096 or imm > 4094:
        raise CompileError(f"B immediate {imm} out of range")
    for reg in (rs1, rs2):
        check_reg(reg)
    imm13 = imm & 0x1FFF
    return (
        (((imm13 >> 12) & 1) << 31)
        | (((imm13 >> 5) & 0x3F) << 25)
        | (rs2 << 20)
        | (rs1 << 15)
        | ((funct3 & 7) << 12)
        | (((imm13 >> 1) & 0xF) << 8)
        | (((imm13 >> 11) & 1) << 7)
        | opcode
    )


def encode_j(imm: int, rd: int, opcode: int) -> int:
    if imm % 2 != 0 or imm < -1048576 or imm > 1048574:
        raise CompileError(f"J immediate {imm} out of range")
    check_reg(rd)
    imm21 = imm & 0x1FFFFF
    return (
        (((imm21 >> 20) & 1) << 31)
        | (((imm21 >> 1) & 0x3FF) << 21)
        | (((imm21 >> 11) & 1) << 20)
        | (((imm21 >> 12) & 0xFF) << 12)
        | (rd << 7)
        | opcode
    )


def compile_source(source: str, auto_halt: bool = True) -> CompileResult:
    parser = Parser(tokenize(source))
    stmts = parser.parse_program()
    return CodeGen(auto_halt=auto_halt).compile(stmts)


def write_hex(path: pathlib.Path, hex_words: list[str]) -> None:
    path.write_text("\n".join(hex_words) + "\n", encoding="utf-8")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Compile a tiny language to the 16-instruction RV32 subset hex.")
    ap.add_argument("source", type=pathlib.Path, help="input .tiny source file")
    ap.add_argument("-o", "--output", type=pathlib.Path, help="output readmemh .hex file")
    ap.add_argument("--asm", type=pathlib.Path, help="optional output assembly file")
    ap.add_argument("--dump-asm", action="store_true", help="print generated assembly to stdout")
    ap.add_argument("--no-auto-halt", action="store_true", help="do not append a final jal x0, 0")
    args = ap.parse_args(argv)

    try:
        source = args.source.read_text(encoding="utf-8")
        result = compile_source(source, auto_halt=not args.no_auto_halt)
        if args.asm is not None:
            args.asm.write_text(result.asm, encoding="utf-8")
        if args.dump_asm:
            print(result.asm, end="")
        if args.output is not None:
            write_hex(args.output, result.hex_words)
        else:
            print("\n".join(result.hex_words))
        return 0
    except (OSError, CompileError) as exc:
        print(f"tinycc: error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
