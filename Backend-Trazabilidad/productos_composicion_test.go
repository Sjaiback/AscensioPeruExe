package main

import (
    "math"
    "testing"
)

func TestGarmentWeightedComposition(t *testing.T) {
    yarns:=map[string][]garmentFiber{
        "A":{{Name:"Baby Alpaca",Percent:30},{Name:"Superfine Alpaca",Percent:70}},
        "B":{{Name:"Baby Alpaca",Percent:20},{Name:"Superfine Alpaca",Percent:80}},
    }
    got,err:=calculateGarmentFibers([]garmentShare{{Code:"A",Percent:50},{Code:"B",Percent:50}},yarns)
    if err!=nil{t.Fatal(err)}
    if len(got)!=2||got[0].Name!="Superfine Alpaca"||got[0].Percent!=75||got[1].Percent!=25{t.Fatalf("Unexpected blend: %#v",got)}
    for _,recipe:=range [][]garmentShare{
        {},{{Code:"A",Percent:99}},{{Code:"A",Percent:100},{Code:"B",Percent:1}},
        {{Code:"A",Percent:50},{Code:"A",Percent:50}},{{Code:"missing",Percent:100}},
        {{Code:"A",Percent:math.NaN()}},{{Code:"A",Percent:math.Inf(1)}},
        {{Code:"A",Percent:33.333},{Code:"B",Percent:66.667}},
    }{if _,err:=calculateGarmentFibers(recipe,yarns);err==nil{t.Fatalf("Accepted invalid recipe: %#v",recipe)}}
}

func TestGarmentRoundingAndCase(t *testing.T) {
    yarns:=map[string][]garmentFiber{
        "A":{{Name:"Baby Alpaca",Percent:50},{Name:"Wool",Percent:50}},
        "B":{{Name:"baby   alpaca",Percent:50},{Name:"Silk",Percent:50}},
    }
    got,err:=calculateGarmentFibers([]garmentShare{{Code:"A",Percent:33.33},{Code:"B",Percent:66.67}},yarns)
    if err!=nil{t.Fatal(err)}
    total:=0;for _,fiber:=range got{total+=int(math.Round(fiber.Percent*100))}
    if total!=10000||len(got)!=3||got[0].Percent!=50{t.Fatalf("Unbalanced or duplicate fibers: %#v",got)}
    if _,err:=calculateGarmentFibers([]garmentShare{{Code:"C",Percent:100}},map[string][]garmentFiber{"C":{{Name:"Wool",Percent:95}}});err==nil{t.Fatal("Accepted invalid master composition")}
}
