#ifndef TYPE_TABLE_H
#define TYPE_TABLE_H

#define TYPE_MAX 4096

typedef enum { 
    BASIC,
    ARRAY, 
    STRUCT_TYPE 
} TypeKind_t;

typedef struct {
    TypeKind_t kind;
    char *label;
    int baseIndex;
    int dimCount;
    int byteSize;
} TypeEntry_t;

extern TypeEntry_t typeRegistry[TYPE_MAX];
extern int registeredTypeCount;

// type management functions

// I don't think giving comments needed here.
int lookup_type(char *name);
int create_array_type(int baseType, int dimension);
int create_struct_type(char *name, int tableIdx);
int register_array_type(int baseType, int dimension);
int register_struct_type(char *name, int tableIdx);
void print_types(void);

#endif // TYPE_TABLE_H
