"""Verify elementary lower-bound certificates about insertions, independently of their generator."""
from pathlib import Path
from urllib.request import urlopen
import subprocess as sp,sys,hashlib
tags=[('schur6-538',26),('schur6-538-b',28)]
hashes={'schur6-538':'9e149c007b778655afd199685ebcc76260604a44f4c322d8aa9a1d96afb71d20',
        'schur6-538-b':'00824bdd056da8543aa66878d3e1a86b123c7a814c701978e8d3c169226c4f58'}
for tag,floor in tags:
    url='https://raw.githubusercontent.com/mysticflounder/schur-538/c330669/'+tag+'.word'
    d=urlopen(url).read();word=list(map(int,d.decode().strip()))
    if hashlib.sha256(d).hexdigest()!=hashes[tag]:raise ValueError('unexpected reference word')
    if len(word)!=538 or set(word)!=set(range(1,7)):raise ValueError('wrong word')
    if any(word[x-1]==word[y-1]==word[x+y-1] for x in range(1,539) for y in range(x,539-x)):
        raise ValueError('not sum-free')
    data=sp.run([sys.argv[1],'--certificate'],input=d,capture_output=True,check=True)
    actual=set();low=539
    for line in data.stdout.splitlines():
        p,k,_,_,*ts=map(int,line.split())
        if not 1<=p<=539 or not 1<=k<=6 or (p,k) in actual or len(ts)%3:raise ValueError('bad case')
        actual.add((p,k));v=[0]+word[:p-1]+[k]+word[p-1:]
        seen=set()
        for x,y,z in zip(ts[::3],ts[1::3],ts[2::3],strict=True):
            if not (1<=x<=y and x+y==z<=539 and v[x]==v[y]==v[z]):raise ValueError('bad triple')
            old={x,y,z}-{p}
            if not old or old&seen:raise ValueError('overlap on a mutable position')
            seen|=old
        matching=len(ts)//3
        # Fix the final colour h at position 539: each equal-h complementary
        # pair needs a distinct edit, disjoint also from any edit at 539.
        pair=min(sum(v[x]==v[539-x]==h for x in range(1,270))+(v[539]!=h)
                 for h in ([k] if p==539 else range(1,7)))
        low=min(low,max(pair,matching))
    if len(actual)!=539*6 or low<floor:raise ValueError('incomplete bound')
    print(tag,hashlib.sha256(d).hexdigest(),len(actual),'cases, at least',low,'old positions must change')
