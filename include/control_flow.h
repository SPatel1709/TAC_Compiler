#ifndef CONTROL_FLOW_H
#define CONTROL_FLOW_H

#include "list.h"

// for bools
typedef struct Bool_s{
    List_t* trueList;   
    List_t* falseList;  
} Bool_t;

// for statements
typedef struct NextList_s{
    List_t* nextList;   
} NextList_t;

#endif
