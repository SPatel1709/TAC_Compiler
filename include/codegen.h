#ifndef CODEGEN_H
#define CODEGEN_H

// instruction types using because in instruction I am adding the instruction number to be backpatched
// if it is goto then only print goto _%d_ else just print the %s that is the assignment operation that we have done
typedef enum{
    ASSIGNMENT,
    GOTO
} InstructionKind_t;

typedef enum{
    INTCONST,
    FLTCONST,
    OFFSET,
    TOFFSET,
    TEMP,
} AddrType_t;

typedef struct Addr_s {
    int tableId;
    int dttype;
    AddrType_t addrtype;
    union {
        int tempval;   
        int offset;    
        int toffset;   
        int ival;
        double fval;   
    } value;
} Addr_t;

extern int tempVarCnt;

// addr creation functions


//creates Addr_t for INTCONST or FLTCONST
Addr_t* create_const_addr(int dttype, int ival, double fval, AddrType_t addrtype);

//creates Addr_t for with absolte offset in symbol table
Addr_t* create_offset_addr(int dttype, int offset, int tableId);

Addr_t* create_toffset_addr(int dttype,int toffset);

//creates a new temporary variable of given baseType
Addr_t* new_temp_var(int datatype);

// generating tac


//creates temp Addr_t for result of binary operation between left and right
Addr_t* gen_binary_op(Addr_t* left, Addr_t* right, const char* op);

//calculating the offset of the array using either toffset value or offset value
Addr_t* gen_array_index(Addr_t* base, Addr_t* index, int elemSize, 
                             int baseOffset, int tableId, int elemType);

// storing the the global instruction variable

//both are used for storing the instructions in the global array
void gen(const char* instruction_str, InstructionKind_t cat, int jumpto);
void gen_conditional_jump(Addr_t* left, const char* relop, Addr_t* right);

// helpers
char* print_term(Addr_t* term);

//widens addr to newType if possible, returns 1 if successful else 0
int widen_type(Addr_t* a, Addr_t* b);


//casts addr to newType if possible, returns new Addr_t
Addr_t* cast_type(Addr_t* a, int toType);

//gives the type of the temp either of the basic 4
char* get_type(int type);

#endif 
